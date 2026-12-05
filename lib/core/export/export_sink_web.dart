import 'dart:js_interop';

import 'package:web/web.dart' as web;

import 'export_sink_base.dart';

export 'export_sink_base.dart';

ExportWriter createExportWriter() => WebExportWriter();

class WebExportWriter implements ExportWriter {
  @override
  Future<String> save({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    final blob = web.Blob(
      <JSAny>[content.toJS].toJS,
      web.BlobPropertyBag(type: '$mimeType;charset=utf-8'),
    );
    final url = web.URL.createObjectURL(blob);
    final anchor = web.HTMLAnchorElement()
      ..href = url
      ..download = fileName;
    web.document.body?.appendChild(anchor);
    anchor.click();
    anchor.remove();
    web.URL.revokeObjectURL(url);
    return fileName;
  }
}
