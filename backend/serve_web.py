import http.server
import os
import socketserver
import sys

PORT = 8080
DIRECTORY = os.path.abspath(
    os.path.join(os.path.dirname(__file__), "..", "frontend", "build", "web")
)


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def end_headers(self):
        # Always serve latest HTML/JS/JSON/WASM/Font assets without stale cache
        clean_path = self.path.split('?')[0].lower()
        if clean_path in ('', '/') or clean_path.endswith(
            ('.html', '.js', '.mjs', '.json', '.wasm', '.otf', '.ttf', '.woff', '.woff2', '.css')
        ):
            self.send_header(
                'Cache-Control', 'no-store, no-cache, must-revalidate, max-age=0'
            )
            self.send_header('Pragma', 'no-cache')
            self.send_header('Expires', '0')
        else:
            self.send_header('Cache-Control', 'public, max-age=86400')

        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Range')
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'require-corp')
        super().end_headers()

    def guess_type(self, path):
        clean = path.split('?')[0]
        mtype = super().guess_type(clean)
        if clean.endswith('.js') or clean.endswith('.mjs'):
            return 'application/javascript'
        if clean.endswith('.wasm'):
            return 'application/wasm'
        if clean.endswith('.json'):
            return 'application/json'
        if clean.endswith('.otf'):
            return 'font/otf'
        if clean.endswith('.ttf'):
            return 'font/ttf'
        return mtype

    def do_GET(self):
        clean = self.path.split('?')[0]
        if clean == '/assets/FontManifest.json':
            manifest_path = os.path.join(DIRECTORY, 'assets', 'FontManifest.json')
            otf_path = os.path.join(DIRECTORY, 'assets', 'fonts', 'MaterialIcons-Regular.otf')
            if os.path.exists(manifest_path):
                with open(manifest_path, 'r', encoding='utf-8') as f:
                    data = f.read()
                ver = int(os.path.getmtime(otf_path)) if os.path.exists(otf_path) else 1
                data = data.replace(
                    'fonts/MaterialIcons-Regular.otf',
                    f'fonts/MaterialIcons-Regular.otf?v={ver}',
                )
                payload = data.encode('utf-8')
                self.send_response(200)
                self.send_header('Content-Type', 'application/json')
                self.send_header('Content-Length', str(len(payload)))
                self.end_headers()
                self.wfile.write(payload)
                return

        file_path = os.path.join(DIRECTORY, clean.lstrip('/'))
        if not os.path.exists(file_path) and '.' not in os.path.basename(clean):
            self.path = '/index.html'
        return super().do_GET()


if __name__ == '__main__':
    print(f"Serving Flutter Web POS from {DIRECTORY} on port {PORT}...")
    socketserver.ThreadingTCPServer.allow_reuse_address = True
    socketserver.ThreadingTCPServer.daemon_threads = True
    with socketserver.ThreadingTCPServer(("0.0.0.0", PORT), Handler) as httpd:
        print(f"Web Server live at http://localhost:{PORT}")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")
            sys.exit(0)
