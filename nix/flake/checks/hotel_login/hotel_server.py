import http.server
import json
import ssl
import subprocess
import sys
import threading

ROUTER_ADDRESS, PORTAL_ADDRESS, API_ADDRESS, WEBSITE_ADDRESS, CERTIFICATE, KEY = sys.argv[1:]
PORTAL_URL = "https://secure.11os.com/portal/mikrotikgateway/"
REDIRECTION_PAGE = f"""<html><head><title>...</title></head><body>
<center>If you are not redirected in a few seconds, click 'continue' below<br>
<form name="redirect" action="{PORTAL_URL}" method="get">
<input type="hidden" name="UI" value="MQ-070-48"><input type="submit" value="continue"></form>
<script language="JavaScript">document.redirect.submit();</script></center></body></html>"""
LOGIN_PAGE = """<html><head><title>FLEMINGS login</title></head><body>
<form name="login" action="/login" method="post"><input type="submit" value="accept"></form>
</body></html>"""
EXPIRY = "2099-01-01T00:00:00+00:00"
DEVICE = {
    "id": "device",
    "name": "quiet hotel",
    "pubkey": "",
    "ipv4_address": "10.64.0.2/32",
    "ipv6_address": "fc00:bbbb:bbbb:bb01::2/128",
    "hijack_dns": False,
    "created": "2026-01-01T00:00:00+00:00",
}


class Site(http.server.BaseHTTPRequestHandler):
    def log_message(self, format, *values):
        print(f"hotel: {type(self).__name__}: {format % values}", flush=True)

    def answer(self, status, text, content_type="text/html", headers=()):
        body = text.encode()
        self.send_response(status)
        self.send_header("Content-Type", content_type)
        self.send_header("Content-Length", str(len(body)))
        for name, value in headers:
            self.send_header(name, value)
        self.end_headers()
        if self.command != "HEAD":
            self.wfile.write(body)

    def request_body(self):
        return self.rfile.read(int(self.headers.get("Content-Length", 0)))


class Router(Site):
    def do_GET(self):
        location = f"{PORTAL_URL}?UI=MQ-070-48&SIP={self.client_address[0]}&OS="
        self.answer(302, REDIRECTION_PAGE, headers=[("Location", location)])


class Portal(Site):
    def do_GET(self):
        self.answer(200, LOGIN_PAGE)

    def do_POST(self):
        self.request_body()
        guest = self.client_address[0]
        element = f"{{ {guest} }}"
        subprocess.run(
            ["nft", "add", "element", "inet", "hotel", "guests", element], check=True
        )
        self.answer(200, "<html><body>welcome</body></html>")


class Website(Site):
    def do_GET(self):
        self.answer(200, "the internet\n")


class Api(Site):
    protocol_version = "HTTP/1.1"

    def json_answer(self, status, value):
        self.answer(status, json.dumps(value), "application/json")

    def do_HEAD(self):
        self.answer(200, "")

    def do_GET(self):
        if self.path.endswith("/accounts/me"):
            self.json_answer(200, {"id": "account", "expiry": EXPIRY})
        elif self.path.endswith("/devices"):
            self.json_answer(200, [DEVICE])
        elif "/devices/" in self.path:
            self.json_answer(200, DEVICE)
        else:
            self.json_answer(404, {"code": "UNKNOWN_PATH"})

    def do_POST(self):
        body = self.request_body()
        if self.path.endswith("/token"):
            self.json_answer(200, {"access_token": "token", "expiry": EXPIRY})
        elif self.path.endswith("/devices"):
            DEVICE["pubkey"] = json.loads(body)["pubkey"]
            self.json_answer(201, DEVICE)
        else:
            self.json_answer(404, {"code": "UNKNOWN_PATH"})

    def do_PUT(self):
        DEVICE["pubkey"] = json.loads(self.request_body())["pubkey"]
        self.json_answer(200, DEVICE)


portal_context = ssl.SSLContext(ssl.PROTOCOL_TLS_SERVER)
portal_context.load_cert_chain(CERTIFICATE, KEY)
portal = http.server.ThreadingHTTPServer((PORTAL_ADDRESS, 443), Portal)
portal.socket = portal_context.wrap_socket(
    portal.socket, server_side=True, do_handshake_on_connect=False
)
servers = [
    http.server.ThreadingHTTPServer((ROUTER_ADDRESS, 80), Router),
    portal,
    http.server.ThreadingHTTPServer((API_ADDRESS, 443), Api),
    http.server.ThreadingHTTPServer((WEBSITE_ADDRESS, 80), Website),
]
for server in servers[1:]:
    threading.Thread(target=server.serve_forever, daemon=True).start()
servers[0].serve_forever()
