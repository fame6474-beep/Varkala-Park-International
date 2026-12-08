import http.server
import json
import os
import socketserver
import sqlite3
import sys
import threading
from urllib.parse import unquote

PORT = 8080
BASE_DIR = os.path.abspath(os.path.join(os.path.dirname(__file__), ".."))
DIRECTORY = os.path.join(BASE_DIR, "frontend", "build", "web")
DATA_DIR = os.path.join(os.path.dirname(os.path.abspath(__file__)), "data")
DB_PATH = os.path.join(DATA_DIR, "pos_history.db")

_db_lock = threading.Lock()


def _init_db():
    os.makedirs(DATA_DIR, exist_ok=True)
    conn = sqlite3.connect(DB_PATH, check_same_thread=False)
    conn.execute("PRAGMA journal_mode=WAL;")
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS orders (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            status TEXT NOT NULL,
            data_json TEXT NOT NULL
        )
        """
    )
    conn.execute(
        """
        CREATE TABLE IF NOT EXISTS kots (
            id TEXT PRIMARY KEY,
            created_at TEXT NOT NULL,
            data_json TEXT NOT NULL
        )
        """
    )
    conn.commit()
    return conn


_db = _init_db()


class Handler(http.server.SimpleHTTPRequestHandler):
    def __init__(self, *args, **kwargs):
        super().__init__(*args, directory=DIRECTORY, **kwargs)

    def end_headers(self):
        # Always serve latest HTML/JS/JSON/WASM/Font/API assets without stale cache
        clean_path = self.path.split('?')[0].lower()
        if (
            clean_path in ('', '/')
            or clean_path.startswith('/api/')
            or clean_path.endswith(
                ('.html', '.js', '.mjs', '.json', '.wasm', '.otf', '.ttf', '.woff', '.woff2', '.css')
            )
        ):
            self.send_header(
                'Cache-Control', 'no-store, no-cache, must-revalidate, max-age=0'
            )
            self.send_header('Pragma', 'no-cache')
            self.send_header('Expires', '0')
        else:
            self.send_header('Cache-Control', 'public, max-age=86400')

        self.send_header('Access-Control-Allow-Origin', '*')
        self.send_header('Access-Control-Allow-Methods', 'GET, POST, DELETE, OPTIONS')
        self.send_header('Access-Control-Allow-Headers', 'Content-Type, Range')
        self.send_header('Cross-Origin-Opener-Policy', 'same-origin')
        self.send_header('Cross-Origin-Embedder-Policy', 'require-corp')
        super().end_headers()

    def _send_json(self, status, payload):
        body = json.dumps(payload).encode('utf-8')
        self.send_response(status)
        self.send_header('Content-Type', 'application/json')
        self.send_header('Content-Length', str(len(body)))
        self.end_headers()
        self.wfile.write(body)

    def _read_json_body(self):
        length = int(self.headers.get('Content-Length', '0') or '0')
        if length <= 0:
            return None
        raw = self.rfile.read(length)
        return json.loads(raw.decode('utf-8'))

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

    def do_OPTIONS(self):
        self.send_response(204)
        self.end_headers()

    def do_GET(self):
        clean = self.path.split('?')[0]

        if clean == '/api/orders':
            with _db_lock:
                rows = _db.execute(
                    "SELECT data_json FROM orders ORDER BY created_at DESC"
                ).fetchall()
            orders = [json.loads(r[0]) for r in rows]
            self._send_json(200, {'orders': orders})
            return

        if clean == '/api/kots':
            with _db_lock:
                rows = _db.execute(
                    "SELECT data_json FROM kots ORDER BY created_at DESC"
                ).fetchall()
            kots = [json.loads(r[0]) for r in rows]
            self._send_json(200, {'kots': kots})
            return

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

    def do_POST(self):
        clean = self.path.split('?')[0]
        try:
            body = self._read_json_body()
        except Exception as exc:
            self._send_json(400, {'error': f'Invalid JSON: {exc}'})
            return

        if clean in ('/api/orders', '/api/orders/bulk'):
            items = body.get('orders', []) if isinstance(body, dict) and 'orders' in body else [body]
            saved = 0
            with _db_lock:
                for item in items:
                    if not isinstance(item, dict) or not item.get('id'):
                        continue
                    _db.execute(
                        """
                        INSERT INTO orders (id, created_at, status, data_json)
                        VALUES (?, ?, ?, ?)
                        ON CONFLICT(id) DO UPDATE SET
                            created_at = excluded.created_at,
                            status = excluded.status,
                            data_json = excluded.data_json
                        """,
                        (
                            str(item['id']),
                            str(item.get('createdAt', '')),
                            str(item.get('status', 'paid')),
                            json.dumps(item),
                        ),
                    )
                    saved += 1
                _db.commit()
            self._send_json(200, {'ok': True, 'saved': saved})
            return

        if clean in ('/api/kots', '/api/kots/bulk'):
            items = body.get('kots', []) if isinstance(body, dict) and 'kots' in body else [body]
            saved = 0
            with _db_lock:
                for item in items:
                    if not isinstance(item, dict) or not item.get('id'):
                        continue
                    _db.execute(
                        """
                        INSERT INTO kots (id, created_at, data_json)
                        VALUES (?, ?, ?)
                        ON CONFLICT(id) DO UPDATE SET
                            created_at = excluded.created_at,
                            data_json = excluded.data_json
                        """,
                        (
                            str(item['id']),
                            str(item.get('createdAt', '')),
                            json.dumps(item),
                        ),
                    )
                    saved += 1
                _db.commit()
            self._send_json(200, {'ok': True, 'saved': saved})
            return

        self._send_json(404, {'error': 'Not found'})

    def do_DELETE(self):
        clean = self.path.split('?')[0]
        if clean.startswith('/api/orders/'):
            order_id = unquote(clean[len('/api/orders/'):]).strip('/')
            with _db_lock:
                _db.execute("DELETE FROM orders WHERE id = ?", (order_id,))
                _db.commit()
            self._send_json(200, {'ok': True})
            return

        if clean.startswith('/api/kots/'):
            kot_id = unquote(clean[len('/api/kots/'):]).strip('/')
            with _db_lock:
                _db.execute("DELETE FROM kots WHERE id = ?", (kot_id,))
                _db.commit()
            self._send_json(200, {'ok': True})
            return

        self._send_json(404, {'error': 'Not found'})


if __name__ == '__main__':
    print(f"Serving Flutter Web POS from {DIRECTORY} on port {PORT}...")
    print(f"Persistent receipt & bill history DB: {DB_PATH}")
    socketserver.ThreadingTCPServer.allow_reuse_address = True
    socketserver.ThreadingTCPServer.daemon_threads = True
    with socketserver.ThreadingTCPServer(("0.0.0.0", PORT), Handler) as httpd:
        print(f"Web Server live at http://localhost:{PORT}")
        try:
            httpd.serve_forever()
        except KeyboardInterrupt:
            print("\nShutting down server.")
            sys.exit(0)
