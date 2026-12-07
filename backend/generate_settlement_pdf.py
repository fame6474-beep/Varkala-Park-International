import fitz  # PyMuPDF
from datetime import datetime

OUTPUT_PATH = r"d:\Hybrid Bar, Restraunt , Hotel rooms , Billing\Hotel_Varkala_Park_Day_End_Settlement.pdf"

def generate_pdf():
    doc = fitz.open()
    page = doc.new_page(width=595.3, height=841.9)  # Standard A4 in points
    
    # Colors
    c_dark = (0.07, 0.07, 0.07)
    c_gold = (0.83, 0.69, 0.22)
    c_grey = (0.4, 0.4, 0.4)
    c_light_grey = (0.95, 0.95, 0.95)
    c_border = (0.8, 0.8, 0.8)
    c_red = (0.8, 0.15, 0.15)
    c_green = (0.1, 0.6, 0.2)

    # 1. Header Box
    page.draw_rect(fitz.Rect(30, 25, 565, 85), fill=(0.1, 0.1, 0.1), color=c_gold, width=1.5)
    page.insert_text(fitz.Point(45, 48), "HOTEL VARKALA PARK INTERNATIONAL", fontsize=16, fontname="helv", fontfile=None, color=c_gold)
    page.insert_text(fitz.Point(45, 63), "HOTEL, RESTAURANT & BAR DAY-END SETTLEMENT LEDGER", fontsize=10, fontname="helv", color=(1, 1, 1))
    page.insert_text(fitz.Point(45, 75), "License No: FL3-24/2026-2027/TVPM  |  Warehouse: WH-MENAMKULAM", fontsize=8, fontname="helv", color=(0.8, 0.8, 0.8))

    now_str = datetime.now().strftime("%d %B %Y")
    page.insert_text(fitz.Point(440, 52), f"DATE: {now_str}", fontsize=9, fontname="helv", color=(1, 1, 1))
    page.insert_text(fitz.Point(440, 68), "STATUS: AUDITED", fontsize=8, fontname="helv", color=(0.2, 0.9, 0.3))

    # 2. KPI Cards Row
    kpis = [
        ("Opening Balance", "Rs. 1,49,072.50", (0.3, 0.3, 0.3)),
        ("IMFL Bar Sales", "Rs. 3,11,040.00", c_gold),
        ("Food Sales", "Rs. 15,002.00", (0.1, 0.5, 0.5)),
        ("Gross Revenue", "Rs. 3,39,807.00", c_green),
        ("Net Closing Cash", "Rs. 3,02,105.50", c_gold)
    ]
    x_start = 30
    w_card = 99
    for i, (title, val, col) in enumerate(kpis):
        r = fitz.Rect(x_start + i * (w_card + 10), 95, x_start + i * (w_card + 10) + w_card, 140)
        page.draw_rect(r, fill=c_light_grey, color=c_border, width=0.8)
        page.insert_text(fitz.Point(r.x0 + 6, r.y0 + 16), title, fontsize=7.5, color=c_grey)
        page.insert_text(fitz.Point(r.x0 + 6, r.y0 + 32), val, fontsize=9.5, color=col)

    # 3. Left Table: Revenue & Digital Settlement
    r_left = fitz.Rect(30, 150, 280, 530)
    page.draw_rect(r_left, color=c_border, width=1)
    page.draw_rect(fitz.Rect(30, 150, 280, 172), fill=(0.92, 0.92, 0.92))
    page.insert_text(fitz.Point(38, 165), "1. REVENUE & DIGITAL SETTLEMENT", fontsize=9, fontname="helv", color=c_dark)

    rev_items = [
        ("IMFL Liquor Sales (Bar Counter)", "Rs. 3,11,040.00", False, c_green),
        ("Food Sales (Restaurant & Kitchen)", "Rs. 15,002.00", False, c_green),
        ("Soda & Soft Drinks", "Rs. 5,980.00", False, c_green),
        ("Nuts & Bar Snacks", "Rs. 3,900.00", False, c_green),
        ("Advance Room Rent (Rooms Rec)", "Rs. 3,885.00", False, c_green),
        ("--------------------------------------------", "-----------------", False, c_grey),
        ("Total Gross Revenue", "Rs. 3,39,807.00", True, c_dark),
        ("", "", False, c_dark),
        ("Less: Non-Cash / Digital Payments", "", True, c_red),
        ("Less: GPay / UPI Received", "-Rs. 73,990.00", False, c_red),
        ("Less: Card Payment Received", "-Rs. 75,775.00", False, c_red),
        ("Less: PinLab POS", "-Rs. 610.00", False, c_red),
        ("Less: Non-Chargeable (NC) Comp", "-Rs. 145.00", False, c_red),
        ("--------------------------------------------", "-----------------", False, c_grey),
        ("Net Physical Cash Collected", "Rs. 1,89,287.00", True, c_green),
    ]

    y = 190
    for label, val, is_bold, color in rev_items:
        if not label:
            y += 8
            continue
        page.insert_text(fitz.Point(38, y), label, fontsize=8, color=color)
        page.insert_text(fitz.Point(210, y), val, fontsize=8, color=color)
        y += 18

    # 4. Right Table: Daily Cash Expenses Ledger
    r_right = fitz.Rect(295, 150, 565, 530)
    page.draw_rect(r_right, color=c_border, width=1)
    page.draw_rect(fitz.Rect(295, 150, 565, 172), fill=(0.92, 0.92, 0.92))
    page.insert_text(fitz.Point(303, 165), "2. DAILY CASH EXPENSES LEDGER", fontsize=9, fontname="helv", color=c_dark)
    page.insert_text(fitz.Point(465, 165), "Total: Rs. 36,254.00", fontsize=8.5, color=c_red)

    exp_items = [
        ("V No 1326", "Food Sale Cash to JMD", "Rs. 15,002.00"),
        ("V No 1327", "Plastic Waste Disposing charge", "Rs. 250.00"),
        ("V No 1328", "Provision Bill (Kitchen Spices & Veg)", "Rs. 310.00"),
        ("V No 1329", "First Aid Medicine", "Rs. 106.00"),
        ("V No 1330", "Soda Signature Bill No 3173", "Rs. 6,720.00"),
        ("V No 1331", "Petrol for Scooty", "Rs. 300.00"),
        ("V No 1332", "Over time To Mr Kishore", "Rs. 566.00"),
        ("V No 1333", "Salary Advance To Mr Habibur rehman", "Rs. 6,000.00"),
        ("V No 1334", "Salary Advance To Mr Imran hussian", "Rs. 4,000.00"),
        ("V No 1335", "Salary Advance To Mr Anil", "Rs. 3,000.00"),
    ]

    y = 195
    for v_no, desc, amt in exp_items:
        page.draw_rect(fitz.Rect(303, y - 10, 345, y + 2), fill=(0.9, 0.9, 0.9))
        page.insert_text(fitz.Point(306, y - 1), v_no, fontsize=7, color=c_grey)
        page.insert_text(fitz.Point(352, y), desc, fontsize=8, color=c_dark)
        page.insert_text(fitz.Point(505, y), amt, fontsize=8, color=c_dark)
        page.draw_line(fitz.Point(303, y + 7), fitz.Point(557, y + 7), color=(0.9, 0.9, 0.9), width=0.5)
        y += 26

    # 5. Reconciliation Banner
    r_reconcile = fitz.Rect(30, 545, 565, 605)
    page.draw_rect(r_reconcile, fill=(0.08, 0.08, 0.08), color=c_gold, width=1.5)
    page.insert_text(fitz.Point(45, 568), "DAILY CASH BALANCE RECONCILIATION", fontsize=11, fontname="helv", color=c_gold)
    page.insert_text(fitz.Point(45, 584), "Opening Cash (Rs. 1,49,072.50) + Net Cash Collections (Rs. 1,89,287.00) - Expenses (Rs. 36,254.00)", fontsize=7.5, color=(0.8, 0.8, 0.8))
    page.insert_text(fitz.Point(400, 580), "Rs. 3,02,105.50", fontsize=18, fontname="helv", color=c_gold)

    # 6. Audit & Signatures Box
    y_sig = 670
    page.draw_line(fitz.Point(50, y_sig), fitz.Point(180, y_sig), color=c_grey, width=0.8)
    page.insert_text(fitz.Point(65, y_sig + 15), "Prepared By (Cashier)", fontsize=8, color=c_dark)

    page.draw_line(fitz.Point(235, y_sig), fitz.Point(365, y_sig), color=c_grey, width=0.8)
    page.insert_text(fitz.Point(245, y_sig + 15), "Verified By (Accountant)", fontsize=8, color=c_dark)

    page.draw_line(fitz.Point(420, y_sig), fitz.Point(550, y_sig), color=c_grey, width=0.8)
    page.insert_text(fitz.Point(425, y_sig + 15), "General Manager / Licensee", fontsize=8, color=c_dark)

    # Footer note
    page.insert_text(fitz.Point(160, 810), "Official Financial Record - Hotel Varkala Park International - Computer Generated", fontsize=7.5, color=c_grey)

    doc.save(OUTPUT_PATH)
    print(f"Successfully generated PDF: {OUTPUT_PATH}")

if __name__ == "__main__":
    generate_pdf()
