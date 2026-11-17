from http.server import SimpleHTTPRequestHandler, ThreadingHTTPServer
from pathlib import Path
from urllib.parse import unquote, urlsplit
import sys

ROOT = Path(__file__).resolve().parent
ALLOWED_FILES = {
    "dashboard.html",
    "manifest.webmanifest",
    "sw.js",
    "icon.svg",
    "supabase-config.js",
}
ALLOWED_DIRS = {"PDFs", "assigments"}


class DashboardHandler(SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=str(ROOT), **kwargs)

    def do_GET(self):
        path = unquote(urlsplit(self.path).path).lstrip("/")
        if path == "":
            self.send_response(302)
            self.send_header("Location", "/dashboard.html")
            self.end_headers()
            return

        if not self.is_allowed(path):
            self.send_error(404)
            return
        super().do_GET()

    def do_HEAD(self):
        path = unquote(urlsplit(self.path).path).lstrip("/")
        if path == "":
            self.send_response(302)
            self.send_header("Location", "/dashboard.html")
            self.end_headers()
            return
        if not self.is_allowed(path):
            self.send_error(404)
            return
        super().do_HEAD()

    @staticmethod
    def is_allowed(path):
        resolved = (ROOT / path).resolve()
        if ROOT not in resolved.parents and resolved != ROOT:
            return False
        parts = Path(path).parts
        resource_root = (ROOT / parts[0]).resolve() if parts else ROOT
        return (
            path in ALLOWED_FILES
            or (
                len(parts) >= 2
                and parts[0] in ALLOWED_DIRS
                and resource_root in resolved.parents
                and resolved.is_file()
            )
        ) and not resolved.is_dir()

    def log_message(self, fmt, *args):
        print(f"{self.address_string()} - {fmt % args}")


if __name__ == "__main__":
    port = int(sys.argv[1]) if len(sys.argv) > 1 else 8000
    server = ThreadingHTTPServer(("0.0.0.0", port), DashboardHandler)
    print(f"EEE server listening on port {port}")
    try:
        server.serve_forever()
    except KeyboardInterrupt:
        pass
    finally:
        server.server_close()
