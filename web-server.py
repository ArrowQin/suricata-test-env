#!/usr/bin/env python3
"""Simple HTTP server for testing"""
import http.server
import socketserver
import sys
import os

PORT = int(sys.argv[1]) if len(sys.argv) > 1 else 8080
HOST = sys.argv[2] if len(sys.argv) > 2 else "0.0.0.0"

class MyHandler(http.server.SimpleHTTPRequestHandler):
    def do_GET(self):
        self.send_response(200)
        self.send_header('Content-type', 'text/html')
        self.end_headers()
        response = f"""<!DOCTYPE html>
<html>
<head><title>Test Server</title></head>
<body>
<h1>Hello from {HOST}:{PORT}</h1>
<p>Path: {self.path}</p>
<p>Client: {self.client_address}</p>
<p>This is a test response for Suricata traffic analysis.</p>
</body>
</html>"""
        self.wfile.write(response.encode())

    def do_POST(self):
        content_length = int(self.headers.get('Content-Length', 0))
        post_data = self.rfile.read(content_length)
        self.send_response(200)
        self.send_header('Content-type', 'application/json')
        self.end_headers()
        response = f'{{"received": {len(post_data)}, "server": "{HOST}:{PORT}"}}'
        self.wfile.write(response.encode())

    def log_message(self, format, *args):
        print(f"[{HOST}:{PORT}] {args[0]}")

with socketserver.TCPServer((HOST, PORT), MyHandler) as httpd:
    print(f"Serving on {HOST}:{PORT}")
    httpd.serve_forever()
