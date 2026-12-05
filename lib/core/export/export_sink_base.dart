/// Platform dependent export writer.
abstract interface class ExportWriter {
  /// Saves [content] and returns a human readable location.
  Future<String> save({
    required String fileName,
    required String content,
    required String mimeType,
  });
}
