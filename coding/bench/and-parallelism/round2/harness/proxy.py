#!/usr/bin/env python3
# A measuring pass-through for the Anthropic Messages API, on a unix socket.
#   PROXY_SOCK (proxy.sock), PROXY_LOG (calls.jsonl), PROXY_CAP_USD (25, per arm)
#   PROXY_STUB=1: no upstream, each request is answered by a fixed reply (a dry run at no cost)
#   PROXY_KEEP=DIR: the first requests of each arm are kept there (their bodies; no header)
#   The arm is the first path part: /E2/v1/messages, /M2/v1/messages.
#   The upstream is $TEST_BASE_URL. The key is put in HERE, from the environment: an agent's
#   own request carries a word in its place. No header and no key is written anywhere.
import json, os, socket, sys, time, threading, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

STUB = os.environ.get("PROXY_STUB") == "1"
UP = os.environ.get("TEST_BASE_URL", "").rstrip("/")
LOG = os.environ.get("PROXY_LOG", "calls.jsonl")
CAP = float(os.environ.get("PROXY_CAP_USD", "25"))
KEEP = os.environ.get("PROXY_KEEP", "")
KEPT = {}
# MODEL: input 4, output 20, cache read 0.2 per million;
# writes 1.25x input (5 minutes), 2x (1 hour)
PRICE = {"in": 4.0, "out": 20.0, "read": 0.2}
lock = threading.Lock()
spent = {}
HOP = {"host", "connection", "keep-alive", "proxy-connection", "te", "trailer",
       "transfer-encoding", "upgrade", "content-length", "accept-encoding",
       "x-api-key", "authorization"}


def cost(u):
    w5 = u.get("cw5m", 0); w1 = u.get("cw1h", 0)
    c = (u.get("input", 0) * PRICE["in"] + u.get("read", 0) * PRICE["read"]
         + w5 * PRICE["in"] * 1.25 + w1 * PRICE["in"] * 2.0
         + u.get("output", 0) * PRICE["out"]) / 1e6
    return round(c, 6)


def usage_of(blob, sse):
    u = {"input": 0, "read": 0, "cw": 0, "cw5m": 0, "cw1h": 0, "output": 0,
         "stop": None}
    def take(x):
        if not isinstance(x, dict):
            return
        if "input_tokens" in x: u["input"] = x["input_tokens"] or 0
        if x.get("cache_read_input_tokens") is not None: u["read"] = x["cache_read_input_tokens"]
        if x.get("cache_creation_input_tokens") is not None: u["cw"] = x["cache_creation_input_tokens"]
        cc = x.get("cache_creation")
        if isinstance(cc, dict):
            u["cw5m"] = cc.get("ephemeral_5m_input_tokens", 0) or 0
            u["cw1h"] = cc.get("ephemeral_1h_input_tokens", 0) or 0
        if x.get("output_tokens") is not None: u["output"] = x["output_tokens"]
    try:
        if sse:
            for line in blob.decode("utf-8", "replace").splitlines():
                if not line.startswith("data:"):
                    continue
                try:
                    ev = json.loads(line[5:].strip())
                except Exception:
                    continue
                if ev.get("type") == "message_start":
                    take(ev.get("message", {}).get("usage"))
                    u["served"] = ev.get("message", {}).get("model")
                elif ev.get("type") == "message_delta":
                    take(ev.get("usage"))
                    u["stop"] = ev.get("delta", {}).get("stop_reason") or u["stop"]
        else:
            j = json.loads(blob)
            take(j.get("usage"))
            u["stop"] = j.get("stop_reason")
            u["served"] = j.get("model")
    except Exception:
        pass
    if u["cw"] and not (u["cw5m"] or u["cw1h"]):
        u["cw5m"] = u["cw"]
    return u


STUB_TEXT = "Stub reply: nothing was done."


def stub(j):
    us = {"input_tokens": 10, "cache_read_input_tokens": 0, "cache_creation_input_tokens": 0, "output_tokens": 5}
    if j.get("stream"):
        ev = [("message_start", {"type": "message_start", "message": {"id": "msg_stub", "type": "message", "role": "assistant",
                 "model": j.get("model"), "content": [], "stop_reason": None, "stop_sequence": None, "usage": us}}),
              ("content_block_start", {"type": "content_block_start", "index": 0, "content_block": {"type": "text", "text": ""}}),
              ("content_block_delta", {"type": "content_block_delta", "index": 0, "delta": {"type": "text_delta", "text": STUB_TEXT}}),
              ("content_block_stop", {"type": "content_block_stop", "index": 0}),
              ("message_delta", {"type": "message_delta", "delta": {"stop_reason": "end_turn", "stop_sequence": None}, "usage": {"output_tokens": 5}}),
              ("message_stop", {"type": "message_stop"})]
        return "text/event-stream", "".join("event: %s\ndata: %s\n\n" % (n, json.dumps(d)) for n, d in ev).encode()
    return "application/json", json.dumps({"id": "msg_stub", "type": "message", "role": "assistant", "model": j.get("model"),
        "content": [{"type": "text", "text": STUB_TEXT}], "stop_reason": "end_turn", "stop_sequence": None, "usage": us}).encode()


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def address_string(self):
        return "local"

    def log_message(self, *a):
        pass

    def answer(self, status, ctype, data):
        self.send_response(status)
        self.send_header("Content-Type", ctype)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        try:
            self.wfile.write(data)
        except Exception:
            pass

    def do_GET(self):
        self.answer(404, "text/plain", b"")

    def do_POST(self):
        parts = self.path.split("/", 2)
        arm = parts[1] if len(parts) > 2 else "?"
        rest = "/" + parts[2] if len(parts) > 2 else self.path
        n = int(self.headers.get("Content-Length", "0") or 0)
        body = self.rfile.read(n)
        info = {"arm": arm, "path": rest, "req_bytes": len(body)}
        j = {}
        try:
            j = json.loads(body)
            info["model"] = j.get("model")
            info["stream"] = bool(j.get("stream"))
            info["effort"] = (j.get("output_config") or {}).get("effort")
            info["thinking"] = (j.get("thinking") or {}).get("type")
            info["messages"] = len(j.get("messages") or [])
            info["tools"] = len(j.get("tools") or [])
            info["max_tokens"] = j.get("max_tokens")
        except Exception:
            pass
        with lock:
            over = spent.get(arm, 0.0) >= CAP
            k = KEPT[arm] = KEPT.get(arm, 0) + 1
        if KEEP and k <= 3:
            with open(os.path.join(KEEP, "%s-request-%d.json" % (arm, k)), "wb") as f:
                f.write(body)
        if over:
            msg = json.dumps({"type": "error", "error": {"type": "invalid_request_error",
                   "message": "benchmark cost cap reached"}}).encode()
            self.answer(400, "application/json", msg)
            self.record(dict(info, status=400, capped=True, t0=time.time(), t1=time.time()))
            return
        if STUB:
            t0 = time.time(); ctype, data = stub(j)
            self.answer(200, ctype, data)
            self.record(dict(info, status=200, stub=True, t0=t0, t1=time.time(), secs=0, cost=0.0, input=10, read=0, cw5m=0, cw1h=0, output=5))
            return
        hdrs = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
        hdrs["x-api-key"] = os.environ["TEST_API_KEY"]
        req = urllib.request.Request(UP + rest, data=body, headers=hdrs, method="POST")
        t0 = time.time()
        try:
            r = urllib.request.urlopen(req, timeout=1800)
            status = r.status
        except urllib.error.HTTPError as e:
            r = e; status = e.code
        except Exception as e:
            msg = json.dumps({"type": "error", "error": {"type": "api_error",
                   "message": "proxy: " + type(e).__name__}}).encode()
            self.answer(502, "application/json", msg)
            self.record(dict(info, status=502, error=type(e).__name__, t0=t0, t1=time.time()))
            return
        ctype = r.headers.get("Content-Type", "")
        sse = "event-stream" in ctype
        self.send_response(status)
        for k, v in r.headers.items():
            if k.lower() not in HOP:
                self.send_header(k, v)
        acc = bytearray()
        tfirst = None
        if sse:
            self.send_header("Transfer-Encoding", "chunked")
            self.end_headers()
            while True:
                chunk = r.read1(65536) if hasattr(r, "read1") else r.read(65536)
                if not chunk:
                    break
                if tfirst is None:
                    tfirst = time.time()
                acc += chunk
                try:
                    self.wfile.write(b"%x\r\n%s\r\n" % (len(chunk), chunk))
                    self.wfile.flush()
                except Exception:
                    pass
            try:
                self.wfile.write(b"0\r\n\r\n"); self.wfile.flush()
            except Exception:
                pass
        else:
            data = r.read()
            acc += data
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            try:
                self.wfile.write(data)
            except Exception:
                pass
        t1 = time.time()
        u = usage_of(bytes(acc), sse)
        rec = dict(info, status=status, t0=t0, t1=t1, secs=round(t1 - t0, 3),
                   ttfb=round((tfirst or t1) - t0, 3), **u)
        rec["cost"] = cost(u) if status < 300 else 0.0
        if status >= 300:
            try:
                rec["error"] = json.loads(bytes(acc)).get("error", {}).get("message", "")[:300]
            except Exception:
                rec["error"] = bytes(acc[:200]).decode("utf-8", "replace")
        self.record(rec)

    def record(self, rec):
        with lock:
            spent[rec["arm"]] = spent.get(rec["arm"], 0.0) + rec.get("cost", 0.0)
            rec["arm_total"] = round(spent[rec["arm"]], 6)
            with open(LOG, "a") as f:
                f.write(json.dumps(rec) + "\n")


class Unix(ThreadingHTTPServer):
    address_family = socket.AF_UNIX
    daemon_threads = True
    request_queue_size = 32

    def server_bind(self):
        self.socket.bind(self.server_address)
        self.server_name = "local"; self.server_port = 0

    def get_request(self):
        c, _ = self.socket.accept()
        return c, ("local", 0)


if __name__ == "__main__":
    sock = os.environ.get("PROXY_SOCK", "proxy.sock")
    if os.path.exists(sock):
        os.unlink(sock)
    # an earlier log of the same file counts toward each arm's cap
    if os.path.exists(LOG):
        for line in open(LOG):
            try:
                x = json.loads(line)
                spent[x["arm"]] = spent.get(x["arm"], 0.0) + x.get("cost", 0.0)
            except Exception:
                pass
    srv = Unix(sock, H)
    print("proxy on", sock, "stub" if STUB else "live", flush=True)
    srv.serve_forever()
