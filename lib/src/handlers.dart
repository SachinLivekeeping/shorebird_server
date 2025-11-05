import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'storage.dart';
import 'models.dart';

Response jsonResponse(Object? body, {int status = HttpStatus.ok}) =>
    Response(status, body: json.encode(body), headers: {'content-type': 'application/json'});

Future<Response> getAppsHandler(Request req) async {
  final apps = storage.listApps().map((a) => a.toJson()).toList();
  return jsonResponse({'data': apps});
}

Future<Response> createAppHandler(Request req) async {
  final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
  final displayName = payload['displayName'] as String? ?? 'unnamed';
  final organizationId = payload['organizationId'] as int? ?? 0;
  final id = storage.createApp(displayName, organizationId);
  final app = storage.apps[id]!;
  return jsonResponse(app.toJson(), status: HttpStatus.created);
}

Future<Response> deleteAppHandler(Request req, String appId) async {
  storage.deleteApp(appId);
  return Response(HttpStatus.noContent);
}

Future<Response> createChannelHandler(Request req, String appId) async {
  final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
  final channel = payload['channel'] as String? ?? payload['name'] as String? ?? 'stable';
  final ch = storage.createChannel(appId, channel);
  return jsonResponse(ch.toJson(), status: HttpStatus.ok);
}

Future<Response> getReleasesHandler(Request req, String appId) async {
  final releases = storage.listReleases(appId).map((r) => r.toJson()).toList();
  return jsonResponse({'data': releases});
}

Future<Response> createReleaseHandler(Request req, String appId) async {
  final r = storage.createRelease(appId);
  return jsonResponse(r.toJson(), status: HttpStatus.created);
}

Future<Response> updateReleaseHandler(Request req, String appId, String releaseId) async {
  final id = int.tryParse(releaseId);
  if (id == null) return Response(HttpStatus.badRequest);
  final payload = json.decode(await req.readAsString()) as Map<String, dynamic>? ?? {};
  final status = payload['status'] as String?;
  final updated = storage.updateRelease(appId, id, status);
  if (updated == null) return Response(HttpStatus.notFound);
  return jsonResponse(updated.toJson());
}

Future<Response> uploadArtifactHandler(Request req, String appId, String releaseId) async {
  // For simplicity: accept the request body and treat as success; create artifact record.
  final id = int.tryParse(releaseId);
  if (id == null) return Response(HttpStatus.badRequest);
  // Try to parse basic fields from headers or query
  final arch = req.url.queryParameters['arch'] ?? 'aarch64';
  final platform = req.url.queryParameters['platform'] ?? 'android';
  // In production you'd parse multipart and upload file to storage.
  final url = 'https://self-host.example/storage/releases/$releaseId/artifacts/${DateTime.now().millisecondsSinceEpoch}';
  final artifact = storage.createArtifact(id, arch, platform, url);
  return jsonResponse(artifact.toJson(), status: HttpStatus.created);
}

Future<Response> getPatchesHandler(Request req, String appId, String releaseId) async {
  final id = int.tryParse(releaseId);
  if (id == null) return Response(HttpStatus.badRequest);
  final patches = storage.listPatches(id);
  return jsonResponse({'data': patches});
}

Future<Response> getCurrentUserHandler(Request req) async {
  // Simple stub user compatible with client tests
  final user = {
    'id': 'test-user',
    'email': 'dev@example.com',
    'hasActiveSubscription': true,
  };
  return jsonResponse(user);
}