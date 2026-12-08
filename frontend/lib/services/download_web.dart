// ignore: avoid_web_libraries_in_flutter, deprecated_member_use
import 'dart:html' as html;
import 'dart:typed_data';

void downloadBytes(Uint8List bytes, String filename,
    {String mimeType = 'application/pdf'}) {
  final blob = html.Blob([bytes], mimeType);
  final url = html.Url.createObjectUrlFromBlob(blob);
  final anchor = html.AnchorElement()
    ..href = url
    ..style.display = 'none'
    ..download = filename;
  html.document.body?.children.add(anchor);
  anchor.click();
  html.document.body?.children.remove(anchor);
  html.Url.revokeObjectUrl(url);
}

void printReceiptHtml(String htmlContent) {
  final printableHtml = htmlContent.replaceFirst(
    '</body>',
    '<div class="no-print" style="margin-top:14px;text-align:center;">'
        '<button onclick="window.print()" style="padding:10px 20px;font-size:14px;font-weight:bold;background:#C62828;color:#fff;border:none;border-radius:6px;cursor:pointer;">Print Now</button>'
        '</div>'
        '<style>@media print { .no-print { display: none !important; } }</style>'
        '</body>',
  );
  final blob = html.Blob([printableHtml], 'text/html');
  final url = html.Url.createObjectUrlFromBlob(blob);
  html.window.open(url, '_blank');
  Future.delayed(const Duration(seconds: 60), () {
    html.Url.revokeObjectUrl(url);
  });
}

void openExternalUrl(String url) {
  html.window.open(url, '_blank');
}
