import 'dart:convert';
import 'dart:io';
import 'package:shelf/shelf.dart';
import 'package:shelf_router/shelf_router.dart';

import 'db.dart';
import 'file_store.dart';
import 'storage_pg.dart';

late final PersistentStorage storage;

Future<void> initPersistentStorage() async {
  final db = await Db.connectFromEnv();
  final fs = FileStore.fromEnv();
  storage = PersistentStorage(db, fs);
}

Handler createHandler() {
  final router = Router();

  // apps
  router.get('/api/v1/apps', (Request req) async {
    final apps = await storage.listApps();
    return Response.ok(json.encode({'data': apps}), headers: {'content-type': 'application/json'});
  });

  router.post('/api/v1/apps', (Request req) async {
    final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
    final displayName = payload['displayName'] as String? ?? 'unnamed';
    final organizationId = payload['organizationId'] as int? ?? 0;
    final id = await storage.createApp(displayName, organizationId);
    final appList = (await storage.listApps()).firstWhere((a) => a['id'] == id);
    return Response(201, body: json.encode(appList), headers: {'content-type': 'application/json'});
  });

  router.delete('/api/v1/apps/<appId>', (Request req, String appId) async {
    await storage.deleteApp(appId);
    return Response(HttpStatus.noContent);
  });

  // channels
  router.post('/api/v1/apps/<appId>/channels', (Request req, String appId) async {
    final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
    final channel = payload['channel'] as String? ?? payload['name'] as String? ?? 'stable';
    final ch = await storage.createChannel(appId, channel);
    return Response.ok(json.encode(ch), headers: {'content-type': 'application/json'});
  });

  // releases
  router.get('/api/v1/apps/<appId>/releases', (Request req, String appId) async {
    final rels = await storage.listReleases(appId);
    return Response.ok(json.encode({'data': rels}), headers: {'content-type': 'application/json'});
  });

  router.post('/api/v1/apps/<appId>/releases', (Request req, String appId) async {
    final r = await storage.createRelease(appId);
    return Response(201, body: json.encode(r), headers: {'content-type': 'application/json'});
  });

  router.patch('/api/v1/apps/<appId>/releases/<releaseId>', (Request req, String appId, String releaseId) async {
    final id = int.tryParse(releaseId);
    if (id == null) return Response(HttpStatus.badRequest);
    final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
    final status = payload['status'] as String?;
    final updated = await storage.updateRelease(appId, id, status);
    if (updated == null) return Response(HttpStatus.notFound);
    return Response.ok(json.encode(updated), headers: {'content-type': 'application/json'});
  });

  // artifacts: accept simple JSON upload (for simplicity). If the client sends multipart,
  // you can extend this to parse multipart; here we also accept raw bytes with query params.
  router.post('/api/v1/apps/<appId>/releases/<releaseId>/artifacts', (Request req, String appId, String releaseId) async {
    final rId = int.tryParse(releaseId);
    if (rId == null) return Response(HttpStatus.badRequest);
    // Try to parse JSON payload with filename/base64 content
    final contentType = req.headers[HttpHeaders.contentTypeHeader] ?? '';
    String arch = req.url.queryParameters['arch'] ?? 'aarch64';
    String platform = req.url.queryParameters['platform'] ?? 'android';

    if (contentType.contains('application/json')) {
      final payload = json.decode(await req.readAsString()) as Map<String, dynamic>;
      final filename = payload['filename'] as String? ?? 'artifact.bin';
      final b64 = payload['contentBase64'] as String? ?? '';
      final bytes = base64.decode(b64);
      final art = await storage.createArtifactFromBytes(releaseId: rId, arch: arch, platform: platform, filename: filename, bytes: bytes);
      return Response(201, body: json.encode(art), headers: {'content-type': 'application/json'});
    } else {
      // Fallback: read raw bytes from body. Use a generated filename
      final bytes = await req.read().expand((b) => b).toList();
      final filename = 'artifact-${DateTime.now().millisecondsSinceEpoch}.bin';
      final art = await storage.createArtifactFromBytes(releaseId: rId, arch: arch, platform: platform, filename: filename, bytes: bytes);
      return Response(201, body: json.encode(art), headers: {'content-type': 'application/json'});
    }
  });

  router.get('/api/v1/apps/<appId>/releases/<releaseId>/patches', (Request req, String appId, String releaseId) async {
    final rId = int.tryParse(releaseId);
    if (rId == null) return Response(HttpStatus.badRequest);
    final patches = await storage.listPatches(rId);
    return Response.ok(json.encode({'data': patches}), headers: {'content-type': 'application/json'});
  });

  router.get('/api/v1/user', (Request req) async {
    final user = {'id': 'self-host-user', 'email': 'admin@local', 'hasActiveSubscription': true};
    return Response.ok(json.encode(user), headers: {'content-type': 'application/json'});
  });

  final handler = Pipeline().addMiddleware(logRequests()).addHandler((Request request) async {
    final response = await router.call(request);
    return response.change(headers: {
      ...response.headers,
      'access-control-allow-origin': '*',
      'access-control-allow-methods': 'GET, POST, PATCH, DELETE, OPTIONS',
      'access-control-allow-headers': 'Content-Type, Authorization',
    });
  });

  return handler;
}