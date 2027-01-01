"""A stand-in for themespace.app. It writes down what it's asked."""
import json, sys
from http.server import BaseHTTPRequestHandler, HTTPServer
from pathlib import Path
from urllib.parse import parse_qs, urlparse

carried = json.loads((Path(__file__).parent / "../lua/themespace/themes.json").read_text())
names = ["new"] + carried["colors"]


def row(id, name, back, **more):
    return {"id": id, "name": name, "dark": "ffffff" + back + "a0b0c0" * (len(names) - 2), **more}


moss = row("K7M2QX9A", "Moss\nby Ada", "0b1a12")
nord = row("nord", "Nord", "000000")
fern = row("KQMXHTZR", "Fern", "0a0b0c")
bad = [
    row("../../x", "A path", "000000"),
    row("OKAY1", "No hex", "zzzzzz"),
    row("OKAY2", "Short", "00"),
    {"id": "OKAY3", "name": ["no"], "dark": moss["dark"]},
    "no",
]


class Site(BaseHTTPRequestHandler):
    def do_GET(self):
        with open(sys.argv[1] + "/asked", "a") as file:
            file.write(self.path + "\n")
        words = parse_qs(urlparse(self.path).query).get("q", [""])[0]
        found = [*bad, moss] if words in ("", "moss & co") else [nord] if words in ("nord", "BCDFG") else [fern] if words == "KQMXHTZR" else []
        body = json.dumps({"colors": names, "themes": found}).encode()
        self.send_response(200)
        self.send_header("Content-Length", str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def log_message(self, *_):
        pass


server = HTTPServer(("127.0.0.1", 0), Site)
print(server.server_port, flush=True)
server.serve_forever()
