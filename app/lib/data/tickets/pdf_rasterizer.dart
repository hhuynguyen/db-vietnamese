import 'dart:typed_data';

import 'package:pdfx/pdfx.dart';

/// Chuyển trang đầu tiên của tệp PDF vé tàu thành ảnh PNG độ phân giải cao.
Future<Uint8List?> renderPdfFirstPageToPng(Uint8List pdfBytes) async {
  PdfDocument? doc;
  PdfPage? page;
  try {
    doc = await PdfDocument.openData(pdfBytes);
    if (doc.pagesCount < 1) return null;
    page = await doc.getPage(1);
    final rendered = await page.render(
      width: page.width * 2,
      height: page.height * 2,
      format: PdfPageImageFormat.png,
      backgroundColor: '#FFFFFF',
    );
    return rendered?.bytes;
  } catch (_) {
    return null;
  } finally {
    await page?.close();
    await doc?.close();
  }
}
