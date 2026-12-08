import 'dart:typed_data';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:intl/intl.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import '../models/models.dart';
import 'download_helper.dart' as dl;

class PdfExportService {
  static Future<Uint8List> generateSettlementPdf(
      DailySettlementSheet sheet) async {
    final pdf = pw.Document();

    final dateStr = DateFormat('dd MMMM yyyy').format(sheet.date);
    final printTimeStr =
        DateFormat('dd-MM-yyyy hh:mm a').format(DateTime.now());

    pdf.addPage(
      pw.Page(
        pageFormat: PdfPageFormat.a4,
        margin: const pw.EdgeInsets.all(28),
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.start,
            children: [
              // Header
              pw.Container(
                padding: const pw.EdgeInsets.only(bottom: 12),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    bottom: pw.BorderSide(color: PdfColors.black, width: 1.5),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'HOTEL VARKALA PARK INTERNATIONAL',
                          style: pw.TextStyle(
                            fontSize: 18,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'HOTEL, RESTAURANT & BAR DAY-END SETTLEMENT LEDGER',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                            color: PdfColors.grey800,
                          ),
                        ),
                        pw.Text(
                          'FL3 License No: FL3-24/2026-2027/TVPM • Varkala, Kerala',
                          style: const pw.TextStyle(
                            fontSize: 9,
                            color: PdfColors.grey700,
                          ),
                        ),
                      ],
                    ),
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.end,
                      children: [
                        pw.Container(
                          padding: const pw.EdgeInsets.symmetric(
                              horizontal: 8, vertical: 4),
                          decoration: pw.BoxDecoration(
                            border: pw.Border.all(color: PdfColors.black),
                            borderRadius: pw.BorderRadius.circular(4),
                          ),
                          child: pw.Text(
                            dateStr.toUpperCase(),
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                        ),
                        pw.SizedBox(height: 3),
                        pw.Text(
                          'Generated: $printTimeStr',
                          style: const pw.TextStyle(
                            fontSize: 8,
                            color: PdfColors.grey600,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),

              pw.SizedBox(height: 14),

              // KPI Summary Boxes
              pw.Row(
                children: [
                  _kpiBox('Opening Balance', sheet.openingBalance),
                  pw.SizedBox(width: 8),
                  _kpiBox('IMFL Bar Sales', sheet.imflSales),
                  pw.SizedBox(width: 8),
                  _kpiBox('Food Sales', sheet.foodSales),
                  pw.SizedBox(width: 8),
                  _kpiBox('Total Revenue', sheet.totalRevenue),
                  pw.SizedBox(width: 8),
                  _kpiBox('Net Closing Cash', sheet.closingBalance,
                      isHighlight: true),
                ],
              ),

              pw.SizedBox(height: 14),

              // Split Section: Collections & Deductions (Left) vs Expenses (Right)
              pw.Row(
                crossAxisAlignment: pw.CrossAxisAlignment.start,
                children: [
                  // Left Side: Collections & Digital Settlements
                  pw.Expanded(
                    flex: 5,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Text(
                            '1. REVENUE & DIGITAL SETTLEMENT',
                            style: pw.TextStyle(
                              fontSize: 10,
                              fontWeight: pw.FontWeight.bold,
                            ),
                          ),
                          pw.Divider(thickness: 0.8, color: PdfColors.grey400),
                          _tableRow('IMFL Liquor Sales (Bar Counter)',
                              sheet.imflSales),
                          _tableRow('Food Sales (Restaurant & Kitchen)',
                              sheet.foodSales),
                          _tableRow(
                              'Soda & Soft Drinks', sheet.sodaSoftDrinksSales),
                          _tableRow('Nuts & Bar Snacks', sheet.nutsSales),
                          _tableRow('Advance Room Rent (Rooms Rec)',
                              sheet.advanceRoomRent),
                          pw.Divider(thickness: 0.5, color: PdfColors.grey400),
                          _tableRow('Total Gross Revenue', sheet.totalRevenue,
                              isBold: true),
                          pw.SizedBox(height: 8),
                          pw.Text(
                            'Less: Non-Cash / Digital Payments',
                            style: pw.TextStyle(
                              fontSize: 9,
                              fontWeight: pw.FontWeight.bold,
                              color: PdfColors.red800,
                            ),
                          ),
                          pw.SizedBox(height: 3),
                          _tableRow(
                              'Less: GPay / UPI Received', -sheet.gpayReceived),
                          _tableRow(
                              'Less: Card Payment Received', -sheet.cardReceived),
                          _tableRow('Less: PinLab POS', -sheet.pinLabReceived),
                          _tableRow('Less: Non-Chargeable (NC) Comp',
                              -sheet.complimentaryNC),
                          pw.Divider(thickness: 0.8, color: PdfColors.grey600),
                          _tableRow(
                            'Net Physical Cash Collected',
                            sheet.netCashCollected,
                            isBold: true,
                          ),
                        ],
                      ),
                    ),
                  ),

                  pw.SizedBox(width: 12),

                  // Right Side: Cash Expenses Ledger
                  pw.Expanded(
                    flex: 6,
                    child: pw.Container(
                      padding: const pw.EdgeInsets.all(10),
                      decoration: pw.BoxDecoration(
                        border: pw.Border.all(color: PdfColors.grey400),
                        borderRadius: pw.BorderRadius.circular(6),
                      ),
                      child: pw.Column(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Row(
                            mainAxisAlignment:
                                pw.MainAxisAlignment.spaceBetween,
                            children: [
                              pw.Text(
                                '2. DAILY CASH EXPENSES LEDGER',
                                style: pw.TextStyle(
                                  fontSize: 10,
                                  fontWeight: pw.FontWeight.bold,
                                ),
                              ),
                              pw.Text(
                                'Total: Rs. ${sheet.totalExpenses.toStringAsFixed(2)}',
                                style: pw.TextStyle(
                                  fontSize: 9,
                                  fontWeight: pw.FontWeight.bold,
                                  color: PdfColors.red800,
                                ),
                              ),
                            ],
                          ),
                          pw.Divider(thickness: 0.8, color: PdfColors.grey400),
                          ...sheet.expenses.map((e) {
                            return pw.Padding(
                              padding:
                                  const pw.EdgeInsets.symmetric(vertical: 2.2),
                              child: pw.Row(
                                children: [
                                  pw.SizedBox(
                                    width: 62,
                                    child: pw.Text(
                                      e.voucherNo,
                                      style: const pw.TextStyle(
                                        fontSize: 7.5,
                                        color: PdfColors.grey700,
                                      ),
                                    ),
                                  ),
                                  pw.Expanded(
                                    child: pw.Text(
                                      e.title,
                                      style: const pw.TextStyle(fontSize: 8),
                                    ),
                                  ),
                                  pw.Text(
                                    'Rs. ${e.amount.toStringAsFixed(2)}',
                                    style: pw.TextStyle(
                                      fontSize: 8,
                                      fontWeight: pw.FontWeight.bold,
                                    ),
                                  ),
                                ],
                              ),
                            );
                          }),
                        ],
                      ),
                    ),
                  ),
                ],
              ),

              pw.SizedBox(height: 14),

              // Final Cash Reconciliation Box
              pw.Container(
                padding:
                    const pw.EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                decoration: pw.BoxDecoration(
                  color: PdfColors.grey100,
                  border: pw.Border.all(color: PdfColors.black, width: 1.2),
                  borderRadius: pw.BorderRadius.circular(6),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Column(
                      crossAxisAlignment: pw.CrossAxisAlignment.start,
                      children: [
                        pw.Text(
                          'DAILY CASH BALANCE RECONCILIATION',
                          style: pw.TextStyle(
                            fontSize: 11,
                            fontWeight: pw.FontWeight.bold,
                          ),
                        ),
                        pw.Text(
                          'Opening Cash (Rs. ${sheet.openingBalance.toStringAsFixed(2)}) + Net Cash Collected (Rs. ${sheet.netCashCollected.toStringAsFixed(2)}) - Total Expenses (Rs. ${sheet.totalExpenses.toStringAsFixed(2)})',
                          style: const pw.TextStyle(
                            fontSize: 8.5,
                            color: PdfColors.grey800,
                          ),
                        ),
                      ],
                    ),
                    pw.Text(
                      'Rs. ${sheet.closingBalance.toStringAsFixed(2)}',
                      style: pw.TextStyle(
                        fontSize: 16,
                        fontWeight: pw.FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),

              pw.Spacer(),

              // Signatures
              pw.Container(
                padding: const pw.EdgeInsets.only(top: 14),
                decoration: const pw.BoxDecoration(
                  border: pw.Border(
                    top: pw.BorderSide(color: PdfColors.grey400, width: 0.8),
                  ),
                ),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    _signatureBox('Prepared By (Cashier)'),
                    _signatureBox('Verified By (Accountant)'),
                    _signatureBox('General Manager / Licensee'),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _kpiBox(String title, double amount,
      {bool isHighlight = false}) {
    return pw.Expanded(
      child: pw.Container(
        padding: const pw.EdgeInsets.all(6),
        decoration: pw.BoxDecoration(
          color: isHighlight ? PdfColors.grey200 : PdfColors.white,
          border: pw.Border.all(
            color: isHighlight ? PdfColors.black : PdfColors.grey400,
            width: isHighlight ? 1.2 : 0.8,
          ),
          borderRadius: pw.BorderRadius.circular(4),
        ),
        child: pw.Column(
          crossAxisAlignment: pw.CrossAxisAlignment.start,
          children: [
            pw.Text(
              title,
              maxLines: 1,
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700),
            ),
            pw.SizedBox(height: 2),
            pw.Text(
              'Rs. ${amount.toStringAsFixed(0)}',
              maxLines: 1,
              style: pw.TextStyle(
                fontSize: 9.5,
                fontWeight: pw.FontWeight.bold,
              ),
            ),
          ],
        ),
      ),
    );
  }

  static pw.Widget _tableRow(String label, double amount,
      {bool isBold = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 2.2),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            '${amount >= 0 ? 'Rs. ' : '-Rs. '}${amount.abs().toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontSize: 8.5,
              fontWeight: isBold ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  static pw.Widget _signatureBox(String label) {
    return pw.Column(
      crossAxisAlignment: pw.CrossAxisAlignment.center,
      children: [
        pw.Container(
          width: 140,
          decoration: const pw.BoxDecoration(
            border: pw.Border(
              bottom: pw.BorderSide(color: PdfColors.grey500, width: 0.8),
            ),
          ),
        ),
        pw.SizedBox(height: 4),
        pw.Text(
          label,
          style: const pw.TextStyle(fontSize: 8.5, color: PdfColors.grey800),
        ),
      ],
    );
  }

  static Future<void> printOrDownloadPdf(DailySettlementSheet sheet) async {
    final pdfBytes = await generateSettlementPdf(sheet);
    final dateStr = DateFormat('yyyy-MM-dd').format(sheet.date);
    final fileName = 'Hotel_Varkala_Park_Settlement_$dateStr.pdf';

    if (kIsWeb) {
      dl.downloadBytes(pdfBytes, fileName);
    } else {
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: fileName,
      );
    }
  }

  /// Generates a formatted 80mm thermal customer bill/receipt PDF for a single [BillOrder].
  static Future<Uint8List> generateReceiptPdf(BillOrder order,
      {StoreProfile? profile}) async {
    final store = profile ?? StoreProfile();
    final pdf = pw.Document();
    final dateStr = DateFormat('dd-MM-yyyy hh:mm a').format(order.createdAt);
    final sectionLabel =
        order.section == 'bar' ? 'BAR & LOUNGE' : 'RESTAURANT & KITCHEN';

    final pageFormat = PdfPageFormat(
      80 * PdfPageFormat.mm,
      double.infinity,
      marginAll: 5 * PdfPageFormat.mm,
    );

    pdf.addPage(
      pw.Page(
        pageFormat: pageFormat,
        build: (pw.Context context) {
          return pw.Column(
            crossAxisAlignment: pw.CrossAxisAlignment.stretch,
            children: [
              pw.Center(
                child: pw.Text(
                  store.hotelName.toUpperCase(),
                  textAlign: pw.TextAlign.center,
                  style: pw.TextStyle(
                    fontSize: 11,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  store.address,
                  textAlign: pw.TextAlign.center,
                  style: const pw.TextStyle(fontSize: 7.5),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'FL3 Lic: ${store.licenseNo}',
                  style: const pw.TextStyle(fontSize: 7),
                ),
              ),
              pw.Center(
                child: pw.Text(
                  'GSTIN: ${store.gstin} • Ph: ${store.phone}',
                  style: const pw.TextStyle(fontSize: 7),
                ),
              ),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 0.8, borderStyle: pw.BorderStyle.dashed),
              pw.Center(
                child: pw.Text(
                  order.isOpen
                      ? 'PROVISIONAL RUNNING TABLE BILL'
                      : 'TAX INVOICE / CUSTOMER RECEIPT',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.Divider(thickness: 0.8, borderStyle: pw.BorderStyle.dashed),
              _receiptMeta('Bill No:', order.id),
              _receiptMeta('Section:', sectionLabel),
              _receiptMeta('Table/Room:', order.tableNumber),
              _receiptMeta('Date:', dateStr),
              _receiptMeta('Cashier:', order.cashierName),
              if (order.guestName.isNotEmpty)
                _receiptMeta(
                  'Guest:',
                  '${order.guestName}${order.guestPhone.isNotEmpty ? ' (${order.guestPhone})' : ''}',
                ),
              pw.SizedBox(height: 4),
              pw.Divider(thickness: 0.8, borderStyle: pw.BorderStyle.dashed),
              pw.Row(
                children: [
                  pw.Expanded(
                    flex: 5,
                    child: pw.Text('Item',
                        style: pw.TextStyle(
                            fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.SizedBox(
                    width: 22,
                    child: pw.Text('Qty',
                        textAlign: pw.TextAlign.center,
                        style: pw.TextStyle(
                            fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.SizedBox(
                    width: 34,
                    child: pw.Text('Rate',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                            fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                  ),
                  pw.SizedBox(
                    width: 40,
                    child: pw.Text('Amt',
                        textAlign: pw.TextAlign.right,
                        style: pw.TextStyle(
                            fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
                  ),
                ],
              ),
              pw.Divider(thickness: 0.5),
              ...order.items.map((item) {
                final name = item['name']?.toString() ?? 'Item';
                final note = item['note']?.toString() ?? '';
                final qty = (item['quantity'] as num?)?.toInt() ?? 1;
                final price = (item['price'] as num?)?.toDouble() ?? 0.0;
                final amt = price * qty;
                return pw.Padding(
                  padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
                  child: pw.Column(
                    crossAxisAlignment: pw.CrossAxisAlignment.start,
                    children: [
                      pw.Row(
                        crossAxisAlignment: pw.CrossAxisAlignment.start,
                        children: [
                          pw.Expanded(
                            flex: 5,
                            child: pw.Text(name,
                                style: const pw.TextStyle(fontSize: 7.5)),
                          ),
                          pw.SizedBox(
                            width: 22,
                            child: pw.Text('$qty',
                                textAlign: pw.TextAlign.center,
                                style: const pw.TextStyle(fontSize: 7.5)),
                          ),
                          pw.SizedBox(
                            width: 34,
                            child: pw.Text(price.toStringAsFixed(0),
                                textAlign: pw.TextAlign.right,
                                style: const pw.TextStyle(fontSize: 7.5)),
                          ),
                          pw.SizedBox(
                            width: 40,
                            child: pw.Text(amt.toStringAsFixed(2),
                                textAlign: pw.TextAlign.right,
                                style: const pw.TextStyle(fontSize: 7.5)),
                          ),
                        ],
                      ),
                      if (note.isNotEmpty)
                        pw.Text('  Note: $note',
                            style: const pw.TextStyle(
                                fontSize: 6.5, color: PdfColors.grey700)),
                    ],
                  ),
                );
              }),
              pw.Divider(thickness: 0.8, borderStyle: pw.BorderStyle.dashed),
              _receiptTotalRow('Subtotal', order.subtotal),
              if (order.alcoholSubtotal > 0)
                _receiptTotalRow(
                    'Liquor (GST Exempt / Bar)', order.alcoholSubtotal),
              if (order.discount > 0)
                _receiptTotalRow(
                    'Discount${order.couponCode.isNotEmpty ? ' (${order.couponCode})' : ''}',
                    -order.discount),
              _receiptTotalRow('Food & Mixers CGST (2.5%)', order.cgst),
              _receiptTotalRow('Food & Mixers SGST (2.5%)', order.sgst),
              if (order.serviceCharge > 0)
                _receiptTotalRow('Service Charge (5%)', order.serviceCharge),
              pw.Divider(thickness: 0.8),
              _receiptTotalRow('GRAND TOTAL', order.total, isGrand: true),
              pw.Divider(thickness: 0.8, borderStyle: pw.BorderStyle.dashed),
              _receiptMeta('Payment:', order.paymentMethod),
              if (order.splitSummary.isNotEmpty &&
                  order.splitSummary != 'Full Bill')
                _receiptMeta('Split:', order.splitSummary),
              pw.SizedBox(height: 8),
              pw.Center(
                child: pw.Text(
                  'Thank you! Visit Again.',
                  style: pw.TextStyle(
                    fontSize: 8.5,
                    fontWeight: pw.FontWeight.bold,
                  ),
                ),
              ),
              pw.SizedBox(height: 2),
              pw.Center(
                child: pw.Text(
                  store.tagline,
                  style: const pw.TextStyle(
                      fontSize: 6.5, color: PdfColors.grey700),
                ),
              ),
            ],
          );
        },
      ),
    );

    return pdf.save();
  }

  static pw.Widget _receiptMeta(String label, String value) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(label,
              style: const pw.TextStyle(fontSize: 7.5, color: PdfColors.grey700)),
          pw.Text(value,
              style:
                  pw.TextStyle(fontSize: 7.5, fontWeight: pw.FontWeight.bold)),
        ],
      ),
    );
  }

  static pw.Widget _receiptTotalRow(String label, double amount,
      {bool isGrand = false}) {
    return pw.Padding(
      padding: const pw.EdgeInsets.symmetric(vertical: 1.5),
      child: pw.Row(
        mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
        children: [
          pw.Text(
            label,
            style: pw.TextStyle(
              fontSize: isGrand ? 10 : 8,
              fontWeight: isGrand ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
          pw.Text(
            'Rs. ${amount.toStringAsFixed(2)}',
            style: pw.TextStyle(
              fontSize: isGrand ? 10 : 8,
              fontWeight: isGrand ? pw.FontWeight.bold : pw.FontWeight.normal,
            ),
          ),
        ],
      ),
    );
  }

  /// Downloads / saves the customer receipt as a PDF file.
  static Future<void> downloadReceiptPdf(BillOrder order,
      {StoreProfile? profile}) async {
    final pdfBytes = await generateReceiptPdf(order, profile: profile);
    final safeTable = order.tableNumber.replaceAll(RegExp(r'[^A-Za-z0-9_-]'), '_');
    final fileName = 'Receipt_${order.id}_$safeTable.pdf';

    if (kIsWeb) {
      dl.downloadBytes(pdfBytes, fileName);
    } else {
      await Printing.sharePdf(bytes: pdfBytes, filename: fileName);
    }
  }

  /// Opens the print dialog directly (thermal HTML frame on Web, native OS print on mobile/desktop).
  static Future<void> printReceipt(BillOrder order,
      {StoreProfile? profile}) async {
    if (kIsWeb) {
      dl.printReceiptHtml(_buildThermalHtml(order, profile: profile));
    } else {
      final pdfBytes = await generateReceiptPdf(order, profile: profile);
      final fileName = 'Receipt_${order.id}.pdf';
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdfBytes,
        name: fileName,
      );
    }
  }

  /// Prints a single Bar or Kitchen KOT ticket.
  static Future<void> printKOT(KOTTicket kot, {StoreProfile? profile}) async {
    final store = profile ?? StoreProfile();
    final timeStr = DateFormat('dd-MM-yyyy hh:mm a').format(kot.createdAt);
    final rows = kot.items.map((i) {
      return '''
        <tr>
          <td style="padding:4px 0;font-weight:bold;">${_escapeHtml(i.name)}</td>
          <td style="text-align:right;font-weight:bold;">${i.quantity} (${_escapeHtml(i.unitNote)})</td>
        </tr>
      ''';
    }).join();

    final htmlStr = '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<title>KOT ${kot.id}</title>
<style>
  @page { size: 80mm auto; margin: 4mm; }
  body { font-family: 'Courier New', monospace; width: 72mm; margin: 0 auto; color: #000; font-size: 13px; }
  .center { text-align: center; }
  .bold { font-weight: bold; }
  .dashed { border-top: 1px dashed #000; margin: 6px 0; }
  table { width: 100%; border-collapse: collapse; font-size: 13px; }
</style>
</head>
<body>
  <div class="center bold">${_escapeHtml(store.hotelName.toUpperCase())}</div>
  <div class="center bold" style="font-size:15px;margin-top:4px;">*** ${_escapeHtml(kot.destination)} KOT ***</div>
  <div class="dashed"></div>
  <div>KOT ID: <b>${_escapeHtml(kot.id)}</b></div>
  <div>Table: <b>${_escapeHtml(kot.tableNumber)}</b></div>
  <div>Order: ${_escapeHtml(kot.orderId)}</div>
  <div>Time: $timeStr</div>
  <div class="dashed"></div>
  <table><tbody>$rows</tbody></table>
  <div class="dashed"></div>
  <div class="center">Status: ${_escapeHtml(kot.status.label)}</div>
</body>
</html>
''';
    if (kIsWeb) {
      dl.printReceiptHtml(htmlStr);
    }
  }

  /// Opens WhatsApp share link with formatted invoice details.
  static void sendReceiptWhatsApp(BillOrder order, {StoreProfile? profile}) {
    final store = profile ?? StoreProfile();
    final itemsText = order.items.map((item) {
      final name = item['name']?.toString() ?? 'Item';
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      return '• $name x$qty = ₹${(price * qty).toStringAsFixed(0)}';
    }).join('\n');

    final msg = '''*${store.hotelName}*
Bill No: ${order.id}
Table/Room: ${order.tableNumber}
Date: ${DateFormat('dd MMM yyyy, hh:mm a').format(order.createdAt)}

$itemsText

Subtotal: ₹${order.subtotal.toStringAsFixed(2)}${order.discount > 0 ? '\nDiscount: -₹${order.discount.toStringAsFixed(2)}' : ''}
GST (5%): ₹${(order.cgst + order.sgst).toStringAsFixed(2)}
*Grand Total: ₹${order.total.toStringAsFixed(2)}* (${order.paymentMethod})

Thank you for visiting!''';

    final cleanPhone = order.guestPhone.replaceAll(RegExp(r'[^0-9]'), '');
    final phonePrefix = cleanPhone.isNotEmpty
        ? (cleanPhone.length == 10 ? '91$cleanPhone' : cleanPhone)
        : '';
    final uri = Uri.parse(
      phonePrefix.isNotEmpty
          ? 'https://wa.me/$phonePrefix?text=${Uri.encodeComponent(msg)}'
          : 'https://wa.me/?text=${Uri.encodeComponent(msg)}',
    );
    dl.openExternalUrl(uri.toString());
  }

  /// Generates and downloads printable Table QR Poster PDF.
  static Future<void> downloadQRPosterPdf(
      List<String> tables, StoreProfile profile, String baseUrl) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Header(
            level: 0,
            child: pw.Text(
              '${profile.hotelName} - Table QR Self-Order Posters',
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold),
            ),
          ),
          pw.Wrap(
            spacing: 16,
            runSpacing: 16,
            children: tables.map((t) {
              final url = '$baseUrl/?table=${Uri.encodeComponent(t)}';
              return pw.Container(
                width: 150,
                padding: const pw.EdgeInsets.all(10),
                decoration: pw.BoxDecoration(
                  border: pw.Border.all(color: PdfColors.black),
                  borderRadius: pw.BorderRadius.circular(8),
                ),
                child: pw.Column(
                  children: [
                    pw.Text(t,
                        style: pw.TextStyle(
                            fontSize: 13, fontWeight: pw.FontWeight.bold)),
                    pw.SizedBox(height: 6),
                    pw.BarcodeWidget(
                      barcode: pw.Barcode.qrCode(),
                      data: url,
                      width: 100,
                      height: 100,
                    ),
                    pw.SizedBox(height: 6),
                    pw.Text('Scan to Order Menu',
                        style: const pw.TextStyle(fontSize: 8)),
                  ],
                ),
              );
            }).toList(),
          ),
        ],
      ),
    );
    final bytes = await pdf.save();
    if (kIsWeb) {
      dl.downloadBytes(bytes, 'Hotel_Varkala_Park_Table_QR_Posters.pdf');
    } else {
      await Printing.sharePdf(
          bytes: bytes, filename: 'Hotel_Varkala_Park_Table_QR_Posters.pdf');
    }
  }

  /// Exports a Sales & Performance Summary PDF report.
  static Future<void> downloadSalesReportPdf({
    required StoreProfile profile,
    required String rangeLabel,
    required double grossRevenue,
    required double netTaxable,
    required double totalGst,
    required double totalDiscount,
    required int settledCount,
    required int openCount,
    required Map<String, double> paymentBreakdown,
    required List<MapEntry<String, int>> topItems,
  }) async {
    final pdf = pw.Document();
    pdf.addPage(
      pw.MultiPage(
        pageFormat: PdfPageFormat.a4,
        build: (context) => [
          pw.Text(profile.hotelName.toUpperCase(),
              style: pw.TextStyle(fontSize: 16, fontWeight: pw.FontWeight.bold)),
          pw.Text('Sales & Performance Analytics Report ($rangeLabel)',
              style: const pw.TextStyle(fontSize: 11, color: PdfColors.grey700)),
          pw.Divider(),
          pw.SizedBox(height: 8),
          _tableRow('Gross Revenue ($settledCount bills)', grossRevenue,
              isBold: true),
          _tableRow('Net Taxable Sales', netTaxable),
          _tableRow('Total GST (CGST + SGST)', totalGst),
          _tableRow('Total Discounts', -totalDiscount),
          pw.SizedBox(height: 8),
          pw.Text('Open Running Tables: $openCount',
              style: pw.TextStyle(fontWeight: pw.FontWeight.bold)),
          pw.SizedBox(height: 12),
          pw.Text('Payment Mode Breakdown',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          ...paymentBreakdown.entries
              .map((e) => _tableRow(e.key, e.value)),
          pw.SizedBox(height: 12),
          pw.Text('Top Selling Items',
              style: pw.TextStyle(fontSize: 12, fontWeight: pw.FontWeight.bold)),
          pw.Divider(),
          ...topItems.map((e) => pw.Padding(
                padding: const pw.EdgeInsets.symmetric(vertical: 2),
                child: pw.Row(
                  mainAxisAlignment: pw.MainAxisAlignment.spaceBetween,
                  children: [
                    pw.Text(e.key, style: const pw.TextStyle(fontSize: 9)),
                    pw.Text('${e.value} sold',
                        style: pw.TextStyle(
                            fontSize: 9, fontWeight: pw.FontWeight.bold)),
                  ],
                ),
              )),
        ],
      ),
    );
    final bytes = await pdf.save();
    if (kIsWeb) {
      dl.downloadBytes(bytes, 'Hotel_Varkala_Park_Sales_Report_$rangeLabel.pdf');
    } else {
      await Printing.sharePdf(
          bytes: bytes,
          filename: 'Hotel_Varkala_Park_Sales_Report_$rangeLabel.pdf');
    }
  }

  static String _escapeHtml(String input) => input
      .replaceAll('&', '&amp;')
      .replaceAll('<', '&lt;')
      .replaceAll('>', '&gt;');

  static String _buildThermalHtml(BillOrder order, {StoreProfile? profile}) {
    final store = profile ?? StoreProfile();
    final dateStr = DateFormat('dd-MM-yyyy hh:mm a').format(order.createdAt);
    final sectionLabel =
        order.section == 'bar' ? 'BAR & LOUNGE' : 'RESTAURANT & KITCHEN';
    final rows = order.items.map((item) {
      final name = _escapeHtml(item['name']?.toString() ?? 'Item');
      final note = _escapeHtml(item['note']?.toString() ?? '');
      final qty = (item['quantity'] as num?)?.toInt() ?? 1;
      final price = (item['price'] as num?)?.toDouble() ?? 0.0;
      final amt = price * qty;
      return '''
        <tr>
          <td style="text-align:left;padding:3px 0;">$name${note.isNotEmpty ? '<br><small style="color:#555;">Note: $note</small>' : ''}</td>
          <td style="text-align:center;">$qty</td>
          <td style="text-align:right;">${price.toStringAsFixed(0)}</td>
          <td style="text-align:right;">${amt.toStringAsFixed(2)}</td>
        </tr>
      ''';
    }).join();

    return '''
<!DOCTYPE html>
<html>
<head>
<meta charset="utf-8" />
<title>Receipt ${order.id}</title>
<style>
  @page { size: 80mm auto; margin: 4mm; }
  body { font-family: 'Courier New', monospace; width: 72mm; margin: 0 auto; color: #000; font-size: 12px; }
  .center { text-align: center; }
  .bold { font-weight: bold; }
  .dashed { border-top: 1px dashed #000; margin: 6px 0; }
  .meta { display: flex; justify-content: space-between; font-size: 11px; margin: 2px 0; }
  table { width: 100%; border-collapse: collapse; font-size: 11px; }
  th { border-bottom: 1px solid #000; padding-bottom: 3px; }
</style>
</head>
<body>
  <div class="center bold" style="font-size:14px;">${_escapeHtml(store.hotelName.toUpperCase())}</div>
  <div class="center" style="font-size:10px;">${_escapeHtml(store.address)}</div>
  <div class="center" style="font-size:10px;">FL3 Lic: ${_escapeHtml(store.licenseNo)}</div>
  <div class="center" style="font-size:10px;">GSTIN: ${_escapeHtml(store.gstin)} • ${_escapeHtml(store.phone)}</div>
  <div class="dashed"></div>
  <div class="center bold">${order.isOpen ? 'PROVISIONAL RUNNING BILL' : 'TAX INVOICE / RECEIPT'}</div>
  <div class="dashed"></div>
  <div class="meta"><span>Bill No:</span><span class="bold">${_escapeHtml(order.id)}</span></div>
  <div class="meta"><span>Section:</span><span>$sectionLabel</span></div>
  <div class="meta"><span>Table/Room:</span><span class="bold">${_escapeHtml(order.tableNumber)}</span></div>
  <div class="meta"><span>Date:</span><span>$dateStr</span></div>
  <div class="meta"><span>Cashier:</span><span>${_escapeHtml(order.cashierName)}</span></div>
  ${order.guestName.isNotEmpty ? '<div class="meta"><span>Guest:</span><span>${_escapeHtml(order.guestName)}</span></div>' : ''}
  <div class="dashed"></div>
  <table>
    <thead>
      <tr>
        <th style="text-align:left;">Item</th>
        <th style="text-align:center;">Qty</th>
        <th style="text-align:right;">Rate</th>
        <th style="text-align:right;">Amt</th>
      </tr>
    </thead>
    <tbody>$rows</tbody>
  </table>
  <div class="dashed"></div>
  <div class="meta"><span>Subtotal</span><span>&#8377;${order.subtotal.toStringAsFixed(2)}</span></div>
  ${order.alcoholSubtotal > 0 ? '<div class="meta"><span>Liquor (GST Exempt / Bar)</span><span>&#8377;${order.alcoholSubtotal.toStringAsFixed(2)}</span></div>' : ''}
  ${order.discount > 0 ? '<div class="meta"><span>Discount${order.couponCode.isNotEmpty ? ' (${_escapeHtml(order.couponCode)})' : ''}</span><span>-&#8377;${order.discount.toStringAsFixed(2)}</span></div>' : ''}
  <div class="meta"><span>Food &amp; Mixers CGST (2.5%)</span><span>&#8377;${order.cgst.toStringAsFixed(2)}</span></div>
  <div class="meta"><span>Food &amp; Mixers SGST (2.5%)</span><span>&#8377;${order.sgst.toStringAsFixed(2)}</span></div>
  ${order.serviceCharge > 0 ? '<div class="meta"><span>Service Charge (5%)</span><span>&#8377;${order.serviceCharge.toStringAsFixed(2)}</span></div>' : ''}
  <div class="dashed"></div>
  <div class="meta bold" style="font-size:14px;"><span>GRAND TOTAL</span><span>&#8377;${order.total.toStringAsFixed(2)}</span></div>
  <div class="dashed"></div>
  <div class="meta"><span>Payment:</span><span class="bold">${_escapeHtml(order.paymentMethod)}</span></div>
  ${order.splitSummary.isNotEmpty && order.splitSummary != 'Full Bill' ? '<div class="meta"><span>Split:</span><span>${_escapeHtml(order.splitSummary)}</span></div>' : ''}
  <br />
  <div class="center bold">Thank you! Visit Again.</div>
</body>
</html>
''';
  }
}
