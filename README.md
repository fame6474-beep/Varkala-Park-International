# Hotel Varkala Park International — Bar & Restaurant POS

Hybrid Bar, Restaurant, Room Billing, KOT Routing, Stock/Vendor Management, CRM & Day-End Settlement System built with **Flutter Web/Desktop** (`frontend/`) and a **Node.js / Python Web Server** (`backend/`).

## Features
- **High-Contrast Light Theme & Elderly-Friendly UX:** Large typography, crisp borders, high-contrast red/amber hospitality palette, two-column login with big touch keypad + one-tap role sign-in, and clear plain-English controls.
- **Dual-Section POS:** Dedicated **Bar & Drinks** (`ml` peg/bottle depletion) and **Food & Kitchen** (`Veg` / `Non-Veg` dietary filters, portion/note options, split billing, table transfer/merge, running open tabs).
- **Bills & Tax Receipts:** Two-pane receipt inspector, unpaid table settlement, thermal preview, WhatsApp sharing, browser print, and PDF invoice download.
- **Live Bar & Kitchen KOT Queue:** Automatic routing between Bar Counter and Kitchen food orders with thermal KOT printing.
- **Stock, Raw Materials & Suppliers:** Live bar depletion chart, low-stock reorder helper, kitchen raw materials ledger, vendor & purchase order tracking.
- **Tables & Guests:** Scannable Table/Room QR codes with PDF poster export, Guest CRM loyalty points, table bookings/waitlist, and promo discount codes.
- **Daily Sales & Cash Closing:** Revenue breakdown analytics and Day-End Settlement ledger with PDF export.

## Project Structure
- `frontend/` — Flutter application (`lib/`, `assets/`, `web/`, `windows/`, `android/`, `ios/`)
- `backend/` — Static release server with font/asset cache control (`serve_web.py`) and Express/MongoDB API modules (`server.js`, `models/`, `controllers/`, `routes/`)

## Quick Start

### 1. Build & Serve Flutter Web
```bash
cd frontend
flutter pub get
flutter build web --release --no-tree-shake-icons
cd ../backend
python serve_web.py
```
Then open `http://localhost:8080`.

### 2. Run Backend API (Optional MongoDB API)
```bash
cd backend
npm install
npm start
```
