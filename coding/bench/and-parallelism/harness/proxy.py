#!/usr/bin/env python3
# A measuring pass-through for the Anthropic Messages API.
#   PROXY_PORT (8899), PROXY_LOG (calls.jsonl), PROXY_CAP_USD (40, per arm)
#   The arm is the first path part: /E/v1/messages, /M/v1/messages.
#   The upstream is $TEST_BASE_URL. No header and no key is written anywhere.
import json, os, sys, time, threading, urllib.request, urllib.error
from http.server import ThreadingHTTPServer, BaseHTTPRequestHandler

UP = os.environ["TEST_BASE_URL"].rstrip("/")
LOG = os.environ.get("PROXY_LOG", "calls.jsonl")
CAP = float(os.environ.get("PROXY_CAP_USD", "40"))
# MODEL: input 4, output 20, cache read 0.2 per million;
# writes 1.25x input (5 minutes), 2x (1 hour)
PRICE = {"in": 4.0, "out": 20.0, "read": 0.2}
lock = threading.Lock()
spent = {}
HOP = {"host", "connection", "keep-alive", "proxy-connection", "te", "trailer",
       "transfer-encoding", "upgrade", "content-length", "accept-encoding"}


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
                elif ev.get("type") == "message_delta":
                    take(ev.get("usage"))
                    u["stop"] = ev.get("delta", {}).get("stop_reason") or u["stop"]
        else:
            j = json.loads(blob)
            take(j.get("usage"))
            u["stop"] = j.get("stop_reason")
    except Exception:
        pass
    if u["cw"] and not (u["cw5m"] or u["cw1h"]):
        u["cw5m"] = u["cw"]
    return u


class H(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *a):
        pass

    def do_GET(self):
        self.send_response(404); self.send_header("Content-Length", "0"); self.end_headers()

    def do_POST(self):
        parts = self.path.split("/", 2)
        arm = parts[1] if len(parts) > 2 else "?"
        rest = "/" + parts[2] if len(parts) > 2 else self.path
        n = int(self.headers.get("Content-Length", "0") or 0)
        body = self.rfile.read(n)
        info = {"arm": arm, "path": rest, "req_bytes": len(body)}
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
        if over:
            msg = json.dumps({"type": "error", "error": {"type": "invalid_request_error",
                   "message": "benchmark cost cap reached"}}).encode()
            self.send_response(400)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers(); self.wfile.write(msg)
            self.record(dict(info, status=400, capped=True, t0=time.time(), t1=time.time()))
            return
        hdrs = {k: v for k, v in self.headers.items() if k.lower() not in HOP}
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
            self.send_response(502)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(msg)))
            self.end_headers(); self.wfile.write(msg)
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


if __name__ == "__main__":
    port = int(os.environ.get("PROXY_PORT", "8899"))
    # an earlier log of the same file counts toward each arm's cap
    if os.path.exists(LOG):
        for line in open(LOG):
            try:
                x = json.loads(line)
                spent[x["arm"]] = spent.get(x["arm"], 0.0) + x.get("cost", 0.0)
            except Exception:
                pass
    srv = ThreadingHTTPServer(("127.0.0.1", port), H)
    srv.daemon_threads = True
    print("proxy on", port, flush=True)
    srv.serve_forever()
