#!/usr/bin/env python3
"""Test fixture: a loopback OpenAI-compatible chat-completions stub.

This is NOT a production model or benchmark runner. It exists to verify that
Bugyguard's local backend wrapper, live.pl local profile and zero-provider
plumbing work entirely offline. Real local inference uses llama.cpp /
llama-server with a quantized GGUF model such as a 1-2 bit Bonsai 8-9B model;
see coding/workflow/LOCAL_MODEL.md.
"""
import argparse
import json
import os
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer


def make_handler(reply_text, log_file, model_name):
    class Handler(BaseHTTPRequestHandler):
        def _send(self, status, obj):
            data = json.dumps(obj).encode("utf-8")
            self.send_response(status)
            self.send_header("Content-Type", "application/json")
            self.send_header("Content-Length", str(len(data)))
            self.end_headers()
            self.wfile.write(data)

        def do_GET(self):
            if self.path == "/health":
                self._send(200, {"status": "ok"})
            elif self.path == "/v1/models":
                self._send(200, {"object": "list", "data": [{"id": model_name, "object": "model"}]})
            else:
                self._send(404, {"error": "not found"})

        def do_POST(self):
            if self.path != "/v1/chat/completions":
                self._send(404, {"error": "not found"})
                return
            length = int(self.headers.get("Content-Length", "0"))
            raw = self.rfile.read(length)
            try:
                req = json.loads(raw.decode("utf-8"))
                msgs = req.get("messages", [])
                text_chars = sum(len(str(m.get("content", ""))) for m in msgs if isinstance(m, dict))
            except Exception as exc:
                self._send(400, {"error": str(exc)})
                return
            rec = {
                "path": self.path,
                "model": req.get("model", ""),
                "message_roles": [m.get("role") for m in msgs if isinstance(m, dict)],
                "prompt_chars": text_chars,
                "max_tokens": req.get("max_tokens"),
                "has_reasoning_effort": "reasoning_effort" in req,
                "has_authorization": bool(self.headers.get("Authorization")),
            }
            with open(log_file, "a", encoding="utf-8") as fh:
                fh.write(json.dumps(rec, sort_keys=True) + "\n")
            usage = {
                "prompt_tokens": max(1, text_chars // 4),
                "completion_tokens": max(1, len(reply_text) // 4),
            }
            usage["total_tokens"] = usage["prompt_tokens"] + usage["completion_tokens"]
            self._send(200, {
                "id": "local-stub-1",
                "object": "chat.completion",
                "model": req.get("model", model_name),
                "choices": [{
                    "index": 0,
                    "message": {"role": "assistant", "content": reply_text},
                    "finish_reason": "stop",
                }],
                "usage": usage,
            })

        def log_message(self, fmt, *args):
            return

    return Handler


def main():
    ap = argparse.ArgumentParser()
    ap.add_argument("--host", default="127.0.0.1")
    ap.add_argument("--port", type=int, default=8099)
    ap.add_argument("--reply-file", required=True)
    ap.add_argument("--log", required=True)
    ap.add_argument("--model-name", default=os.environ.get("LOCAL_MODEL_NAME", "bonsai-9b-q2"))
    args = ap.parse_args()
    with open(args.reply_file, "r", encoding="utf-8") as fh:
        reply = fh.read().strip()
    srv = ThreadingHTTPServer((args.host, args.port), make_handler(reply, args.log, args.model_name))
    print(f"local stub listening on http://{args.host}:{args.port}", flush=True)
    try:
        srv.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        srv.server_close()
    return 0


if __name__ == "__main__":
    sys.exit(main())
