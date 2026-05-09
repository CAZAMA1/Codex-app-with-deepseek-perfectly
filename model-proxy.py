"""Tiny proxy that rewrites OpenAI model names to DeepSeek-compatible ones before forwarding to codex-relay."""
from http.server import HTTPServer, BaseHTTPRequestHandler
import urllib.request
import urllib.error
import json
import sys

RELAY_HOST = "http://127.0.0.1:4446"
LISTEN_PORT = 4445

MODEL_MAP = {
    "gpt-5.4-mini": "deepseek-v4-flash",
    "gpt-5.4": "deepseek-v4-flash",
    "gpt-5.5": "deepseek-v4-pro",
    "gpt-5": "deepseek-v4-pro",
}


class ProxyHandler(BaseHTTPRequestHandler):
    def do_request(self, method):
        body = None
        content_length = int(self.headers.get("Content-Length", 0))
        if content_length > 0:
            body = self.rfile.read(content_length)

        target_url = f"{RELAY_HOST}{self.path}"
        req = urllib.request.Request(target_url, data=body, method=method)

        forward_headers = [
            "Content-Type", "Authorization", "Accept", "User-Agent",
            "X-Request-Id", "X-Api-Key",
        ]
        for h in forward_headers:
            v = self.headers.get(h)
            if v:
                req.add_header(h, v)

        try:
            resp = urllib.request.urlopen(req, timeout=120)
            self.send_response(resp.status)
            self.send_header("Content-Type", resp.headers.get("Content-Type", "application/json"))
            self.end_headers()
            self.wfile.write(resp.read())
        except urllib.error.HTTPError as e:
            self.send_response(e.code)
            self.end_headers()
            self.wfile.write(e.read())

    def do_POST(self):
        body = None
        content_length = int(self.headers.get("Content-Length", 0))
        if content_length > 0:
            body = self.rfile.read(content_length)

        # Rewrite model names
        if body and self.path in ("/v1/responses", "/v1/chat/completions"):
            try:
                data = json.loads(body)
                model = data.get("model", "")
                if model in MODEL_MAP:
                    new_model = MODEL_MAP[model]
                    print(f"[model-map] {model} -> {new_model}")
                    data["model"] = new_model
                    body = json.dumps(data).encode("utf-8")
            except json.JSONDecodeError:
                pass

        target_url = f"{RELAY_HOST}{self.path}"
        req = urllib.request.Request(target_url, data=body, method="POST")

        forward_headers = [
            "Content-Type", "Authorization", "Accept", "User-Agent",
            "X-Request-Id", "X-Api-Key",
        ]
        for h in forward_headers:
            v = self.headers.get(h)
            if v:
                req.add_header(h, v)

        try:
            resp = urllib.request.urlopen(req, timeout=120)
            self.send_response(resp.status)
            self.send_header("Content-Type", resp.headers.get("Content-Type", "application/json"))
            self.end_headers()
            self.wfile.write(resp.read())
        except urllib.error.HTTPError as e:
            self.send_response(e.code)
            self.end_headers()
            self.wfile.write(e.read())

    def do_GET(self):
        target_url = f"{RELAY_HOST}{self.path}"
        req = urllib.request.Request(target_url, method="GET")
        try:
            resp = urllib.request.urlopen(req, timeout=30)
            self.send_response(resp.status)
            self.send_header("Content-Type", resp.headers.get("Content-Type", "application/json"))
            self.end_headers()
            self.wfile.write(resp.read())
        except urllib.error.HTTPError as e:
            self.send_response(e.code)
            self.end_headers()
            self.wfile.write(e.read())


if __name__ == "__main__":
    print(f"[model-proxy] Listening on http://127.0.0.1:{LISTEN_PORT}")
    print(f"[model-proxy] Forwarding to {RELAY_HOST}")
    print(f"[model-proxy] Model map: {MODEL_MAP}")
    server = HTTPServer(("127.0.0.1", LISTEN_PORT), ProxyHandler)
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        print("\n[model-proxy] Shutting down")
        server.shutdown()
