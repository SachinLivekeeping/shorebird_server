import 'dart:io';
import 'package:path/path.dart' as p;

/// Local file store with a simple S3-compatible hook placeholder.
/// env:
/// - FILE_STORAGE_PATH (directory path, default ./storage)
/// - ARTIFACT_BASE_URL (public base url used to compose returned URLs)
class FileStore {
  final Directory baseDir;
  final Uri baseUrl;

  FileStore._(this.baseDir, this.baseUrl);

  factory FileStore.fromEnv() {
    final path = Platform.environment['FILE_STORAGE_PATH'] ?? './storage';
    final baseUrlStr = Platform.environment['ARTIFACT_BASE_URL'] ?? 'http://localhost:8080/storage';
    final d = Directory(path);
    if (!d.existsSync()) d.createSync(recursive: true);
    return FileStore._(d, Uri.parse(baseUrlStr));
  }

  /// Saves bytes for an artifact and returns a public URL (baseUrl/path).
  Future<Uri> saveArtifact(int releaseId, String filename, List<int> bytes) async {
    final relDir = Directory(p.join(baseDir.path, 'releases', releaseId.toString()));
    if (!relDir.existsSync()) relDir.createSync(recursive: true);
    final file = File(p.join(relDir.path, filename));
    await file.writeAsBytes(bytes);
    final relativePath = p.join('releases', releaseId.toString(), filename);
    return baseUrl.replace(path: p.join(baseUrl.path, relativePath));
  }
}