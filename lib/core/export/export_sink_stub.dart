import 'export_sink_base.dart';

export 'export_sink_base.dart';

ExportWriter createExportWriter() => StubExportWriter();

class StubExportWriter implements ExportWriter {
  @override
  Future<String> save({
    required String fileName,
    required String content,
    required String mimeType,
  }) {
    throw UnsupportedError('当前平台不支持文件导出');
  }
}
