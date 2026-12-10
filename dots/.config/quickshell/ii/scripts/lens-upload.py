"""Hand a PNG to the default browser for a same-session Google Lens upload."""

import base64
from http.server import BaseHTTPRequestHandler, HTTPServer
import secrets
import subprocess
import sys
import time


# shortcut: Google exposes no public Lens upload API, update the form if Chromium changes its endpoint.
def upload_page(image):
    encoded = base64.b64encode(image).decode("ascii")
    return f"""<!doctype html>
<meta charset="utf-8">
<title>Google Lens</title>
<form action="https://lens.google.com/v3/upload" method="post" enctype="multipart/form-data">
    <input type="file" name="encoded_image" hidden>
    <button type="submit" disabled>Search with Google Lens</button>
</form>
<noscript>JavaScript is required to send your selection to Google Lens.</noscript>
<script>
    const input = document.querySelector('input');
    const bytes = Uint8Array.from(atob('{encoded}'), character => character.charCodeAt(0));
    const transfer = new DataTransfer();
    transfer.items.add(new File([bytes], 'selection.png', {{ type: 'image/png' }}));
    input.files = transfer.files;
    input.form.querySelector('button').disabled = false;
    input.form.submit();
</script>
""".encode()


def main():
    image = sys.stdin.buffer.read()
    if not image.startswith(b"\x89PNG\r\n\x1a\n"):
        return 1
    page = upload_page(image)
    path = "/" + secrets.token_urlsafe(24)
    served = False

    class UploadHandler(BaseHTTPRequestHandler):
        timeout = 2

        def do_GET(self):
            nonlocal served
            if self.path != path:
                self.send_error(404)
                return
            self.send_response(200)
            self.send_header("Content-Type", "text/html; charset=utf-8")
            self.send_header("Content-Length", str(len(page)))
            self.send_header("Cache-Control", "no-store")
            self.send_header("Referrer-Policy", "no-referrer")
            self.end_headers()
            self.wfile.write(page)
            served = True

        def log_message(self, *_args):
            pass

    with HTTPServer(("127.0.0.1", 0), UploadHandler) as server:
        server.timeout = 1
        browser = subprocess.Popen(
            ["xdg-open", f"http://127.0.0.1:{server.server_port}{path}"],
            stdin=subprocess.DEVNULL,
        )
        deadline = time.monotonic() + 30
        while not served and time.monotonic() < deadline:
            if browser.poll() not in (None, 0):
                break
            server.handle_request()
    return 0 if served else 1


if __name__ == "__main__":
    sys.exit(main())
