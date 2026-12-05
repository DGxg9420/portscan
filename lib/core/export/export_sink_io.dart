import 'dart:io';

import 'package:path_provider/path_provider.dart';

import 'export_sink_base.dart';

export 'export_sink_base.dart';

ExportWriter createExportWriter() => IoExportWriter();

class IoExportWriter implements ExportWriter {
  @override
  Future<String> save({
    required String fileName,
    required String content,
    required String mimeType,
  }) async {
    Directory? directory;
    try {
      directory = await getDownloadsDirectory();
    } catch (_) {
      directory = null;
    }
    directory ??= await getApplicationDocumentsDirectory();

    final file = File('${directory.path}${Platform.pathSeparator}$fileName');
    await file.writeAsString(content, flush: true);
    return file.path;
  }
}
