import 'dart:convert';
import 'dart:math';
import 'package:uuid/uuid.dart';
import 'db.dart';
import 'file_store.dart';

class PersistentStorage {
  final Db _db;
  final FileStore _fileStore;
  final _uuid = Uuid();

  PersistentStorage(this._db, this._fileStore);

  // Apps
  Future<String> createApp(String displayName, int organizationId) async {
    final id = _uuid.v4();
    await _db.execute(
      'INSERT INTO apps (id, display_name, organization_id) VALUES (@id, @displayName, @org)',
      substitutionValues: {
        'id': id,
        'displayName': displayName,
        'org': organizationId,
      },
    );
    return id;
  }

  Future<List<Map<String, dynamic>>> listApps() async {
    final res = await _db.query('SELECT id, display_name, organization_id FROM apps ORDER BY created_at DESC');
    return res.map((row) => {
          'id': row[0] as String,
          'displayName': row[1] as String,
          'organizationId': row[2] as int,
        }).toList();
  }

  Future<bool> deleteApp(String id) async {
    final changed = await _db.execute('DELETE FROM apps WHERE id = @id', substitutionValues: {'id': id});
    return changed > 0;
  }

  // Channels
  Future<Map<String, dynamic>> createChannel(String appId, String name) async {
    final res = await _db.query(
      'INSERT INTO channels (app_id, name) VALUES (@appId, @name) RETURNING id, app_id, name',
      substitutionValues: {'appId': appId, 'name': name},
    );
    final row = res.first;
    return {'id': row[0] as int, 'appId': row[1] as String, 'name': row[2] as String};
  }

  // Releases
  Future<Map<String, dynamic>> createRelease(String appId) async {
    final res = await _db.query(
      'INSERT INTO releases (app_id, status) VALUES (@appId, @status) RETURNING id, app_id, status',
      substitutionValues: {'appId': appId, 'status': 'draft'},
    );
    final row = res.first;
    return {'id': row[0] as int, 'appId': row[1] as String, 'status': row[2] as String?};
  }

  Future<List<Map<String, dynamic>>> listReleases(String appId) async {
    final res = await _db.query(
      'SELECT id, app_id, status FROM releases WHERE app_id = @appId ORDER BY created_at DESC',
      substitutionValues: {'appId': appId},
    );
    return res.map((r) => {'id': r[0] as int, 'appId': r[1] as String, 'status': r[2] as String?}).toList();
  }

  Future<Map<String, dynamic>?> updateRelease(String appId, int releaseId, String? status) async {
    final res = await _db.query(
      'UPDATE releases SET status = @status WHERE id = @id AND app_id = @appId RETURNING id, app_id, status',
      substitutionValues: {'status': status, 'id': releaseId, 'appId': appId},
    );
    if (res.isEmpty) return null;
    final r = res.first;
    return {'id': r[0] as int, 'appId': r[1] as String, 'status': r[2] as String?};
  }

  // Artifacts
  Future<Map<String, dynamic>> createArtifactFromBytes({
    required int releaseId,
    required String arch,
    required String platform,
    required String filename,
    required List<int> bytes,
  }) async {
    final uri = await _fileStore.saveArtifact(releaseId, filename, bytes);
    final res = await _db.query(
      'INSERT INTO artifacts (release_id, arch, platform, url) VALUES (@releaseId, @arch, @platform, @url) RETURNING id, release_id, arch, platform, url',
      substitutionValues: {
        'releaseId': releaseId,
        'arch': arch,
        'platform': platform,
        'url': uri.toString(),
      },
    );
    final r = res.first;
    return {
      'id': r[0] as int,
      'releaseId': r[1] as int,
      'arch': r[2] as String,
      'platform': r[3] as String,
      'url': r[4] as String,
    };
  }

  Future<List<Map<String, dynamic>>> listArtifacts(int releaseId) async {
    final res = await _db.query(
      'SELECT id, release_id, arch, platform, url FROM artifacts WHERE release_id = @releaseId',
      substitutionValues: {'releaseId': releaseId},
    );
    return res.map((r) => {
          'id': r[0] as int,
          'releaseId': r[1] as int,
          'arch': r[2] as String,
          'platform': r[3] as String,
          'url': r[4] as String,
        }).toList();
  }

  // Patches - stub; implement as needed
  Future<List<Map<String, dynamic>>> listPatches(int releaseId) async => [];
}