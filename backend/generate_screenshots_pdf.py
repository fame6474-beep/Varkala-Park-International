import os
import fitz  # PyMuPDF
from PIL import Image

SHOT_DIR = r"C:\Users\abhij\.gemini\antigravity\brain\82313540-feaa-4bcc-a900-593f221e9ccf\browser_sandbox\screenshots"
OUTPUT_PDF = r"d:\Hybrid Bar, Restraunt , Hotel rooms , Billing\Hotel_Varkala_Park_All_Pages_Screenshots.pdf"

PAGES = [
    (
        "step_10_shot_1.png",
        "Staff PIN & Authentication Login Screen",
        "Role-based access (Owner/Admin, Manager, Bartender, Cashier) with Online Mandatory Firebase sync indicator.",
    ),
    (
        "step_10_shot_2.png",
        "Bar & Lounge POS (Liquor, Beer & Counter Billing)",
        "Brand bottle photos, 30ml peg & pint stock depletion bars, table selector (BAR-1), GST calculation, and UPI/Cash/Card checkout.",
    ),
    (
        "step_12_shot_1.png",
        "Restaurant & Kitchen POS (Dining & Room Service)",
        "Kerala Specials, Biryani, Curries & Porotta with Veg/Non-Veg filter, room service tables, and Kitchen KOT dispatch.",
    ),
    (
        "step_14_shot_1.png",
        "Thermal Customer Receipt Modal (Printable & PDF)",
        "Auto-opens after checkout with FL3 License, GSTIN, itemized GST breakdown, Print dialog trigger, and Save/Download PDF.",
    ),
    (
        "step_16_shot_1.png",
        "Billing & Customer Receipts Register",
        "Dedicated Billing tab with KPI totals, section & payment filters, and instant Receipt, Print, and Save PDF actions per bill.",
    ),
    (
        "step_16_shot_2.png",
        "Live KOT Queue (Bar Counter & Kitchen Lanes)",
        "Real-time routing splitting bar drinks to Bar Counter Queue and food dishes to Kitchen Queue with status progression.",
    ),
    (
        "step_18_shot_1.png",
        "Stock Register & AI Inventory Management",
        "Live Spirits/Beers stock bar chart, AI burn-rate reorder alerts, category tabs, and quick Restock controls.",
    ),
    (
        "step_18_shot_2.png",
        "Hotel & Bar Day-End Settlement Ledger (Day Accounts)",
        "Daily collections (IMFL, Food, Soda, Nuts, Advance Room Rent), digital deductions, vouchers V No 1326-1335, and PDF export.",
    ),
    (
        "step_18_shot_3.png",
        "Sync & Bills (Real-Time Firebase Cloud Sync)",
        "Network-mandatory Firestore sync setup guide, cloud verification button, and live bill order history with Receipt viewer.",
    ),
]


def build_pdf():
    doc = fitz.open()
    page_w, page_h = 842.0, 595.0  # A4 Landscape

    c_bg = (0.07, 0.07, 0.07)
    c_card = (0.12, 0.12, 0.12)
    c_gold = (0.83, 0.69, 0.22)
    c_white = (0.96, 0.96, 0.96)
    c_muted = (0.68, 0.68, 0.72)

    total = len(PAGES)
    for idx, (filename, title, subtitle) in enumerate(PAGES, start=1):
        img_path = os.path.join(SHOT_DIR, filename)
        if not os.path.exists(img_path):
            raise FileNotFoundError(f"Missing screenshot: {img_path}")

        with Image.open(img_path) as im:
            img_w, img_h = im.size

        page = doc.new_page(width=page_w, height=page_h)
        # Full dark background
        page.draw_rect(fitz.Rect(0, 0, page_w, page_h), fill=c_bg, color=None)

        # Header banner
        header_rect = fitz.Rect(24, 18, page_w - 24, 62)
        page.draw_rect(header_rect, fill=c_card, color=c_gold, width=1.0)
        page.insert_text(
            fitz.Point(36, 36),
            f"{idx}. {title}",
            fontsize=13,
            fontname="helv",
            color=c_gold,
        )
        page.insert_text(
            fitz.Point(36, 52),
            subtitle,
            fontsize=8.5,
            fontname="helv",
            color=c_muted,
        )
        page.insert_text(
            fitz.Point(page_w - 135, 42),
            f"Page {idx} of {total}",
            fontsize=10,
            fontname="helv",
            color=c_white,
        )

        # Image frame area
        avail_x0, avail_y0 = 24.0, 72.0
        avail_x1, avail_y1 = page_w - 24.0, page_h - 26.0
        avail_w = avail_x1 - avail_x0
        avail_h = avail_y1 - avail_y0

        scale = min(avail_w / img_w, avail_h / img_h)
        draw_w = img_w * scale
        draw_h = img_h * scale
        left = avail_x0 + (avail_w - draw_w) / 2.0
        top = avail_y0 + (avail_h - draw_h) / 2.0
        img_rect = fitz.Rect(left, top, left + draw_w, top + draw_h)

        page.insert_image(img_rect, filename=img_path)
        page.draw_rect(img_rect, color=(0.35, 0.35, 0.35), width=0.8)

        # Footer
        page.insert_text(
            fitz.Point(24, page_h - 10),
            "Hotel Varkala Park International  •  Hybrid Bar, Restaurant & Billing System",
            fontsize=8,
            fontname="helv",
            color=c_muted,
        )

    doc.save(OUTPUT_PDF)
    print(f"Saved {total}-page screenshot PDF to: {OUTPUT_PDF}")


if __name__ == "__main__":
    build_pdf()
