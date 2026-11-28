#!/usr/bin/env python3
"""Local HTTP forwarder: 127.0.0.1:26657 -> Onyx RPC via egress proxy.

gnokey (Go) tidak memakai env proxy VM, jadi koneksi langsungnya gagal TLS.
Script ini menerima HTTP biasa di localhost lalu meneruskan ke
https://rpc.onyx.testnets.gno.land:443 lewat egress proxy (CONNECT+TLS).
Kredensial proxy dibaca dari env https_proxy saat runtime, tidak dicetak.
"""
import http.client
import os
import ssl
import sys
from http.server import BaseHTTPRequestHandler, ThreadingHTTPServer
from urllib.parse import urlparse

TARGET_HOST = "rpc.onyx.testnets.gno.land"
TARGET_PORT = 443
LISTEN = ("127.0.0.1", 26657)


def proxy_parts():
    raw = os.environ.get("https_proxy") or os.environ.get("HTTPS_PROXY") or ""
    u = urlparse(raw)
    return u.hostname, u.port or 3128, u.username, u.password


class Handler(BaseHTTPRequestHandler):
    protocol_version = "HTTP/1.1"

    def log_message(self, *args):
        pass

    def _forward(self):
        length = int(self.headers.get("Content-Length") or 0)
        body = self.rfile.read(length) if length else b""
        phost, pport, puser, ppass = proxy_parts()
        conn = http.client.HTTPSConnection(
            phost, pport, context=ssl.create_default_context(), timeout=60
        )
        headers = {}
        if puser:
            import base64

            token = base64.b64encode(f"{puser}:{ppass or ''}".encode()).decode()
            headers["Proxy-Authorization"] = f"Basic {token}"
        conn.set_tunnel(TARGET_HOST, TARGET_PORT, headers=headers)
        fwd_headers = {
            k: v
            for k, v in self.headers.items()
            if k.lower() not in ("host", "content-length", "connection")
        }
        fwd_headers["Host"] = TARGET_HOST
        conn.request(self.command, self.path, body=body, headers=fwd_headers)
        resp = conn.getresponse()
        data = resp.read()
        self.send_response(resp.status)
        for k, v in resp.getheaders():
            if k.lower() in ("transfer-encoding", "connection", "content-length"):
                continue
            self.send_header(k, v)
        self.send_header("Content-Length", str(len(data)))
        self.end_headers()
        self.wfile.write(data)
        conn.close()

    do_GET = _forward
    do_POST = _forward


if __name__ == "__main__":
    print(f"forwarding {LISTEN} -> https://{TARGET_HOST}:{TARGET_PORT}", flush=True)
    ThreadingHTTPServer(LISTEN, Handler).serve_forever()
