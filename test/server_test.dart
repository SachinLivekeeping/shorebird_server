import 'dart:convert';
import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf_test_handler/shelf_test_handler.dart';
import 'package:test/test.dart';
import 'package:shorebird_self_host_server/shorebird_server.dart';

void main() {
  final handler = createHandler();
  final server = ShelfTestHandler(handler);

  tearDownAll(() => server.close());

  test('creates an app and lists it', () async {
    final resp = await server.post('/api/v1/apps', body: json.encode({
      'displayName': 'myapp',
      'organizationId': 42,
    }), headers: {
      HttpHeaders.contentTypeHeader: 'application/json',
    });
    expect(resp.statusCode, 201);
    final created = json.decode(await resp.readAsString()) as Map;
    expect(created['displayName'], 'myapp');

    final listResp = await server.get('/api/v1/apps');
    expect(listResp.statusCode, 200);
    final body = json.decode(await listResp.readAsString()) as Map;
    final data = body['data'] as List;
    expect(data.any((e) => e['displayName'] == 'myapp'), isTrue);
  });

  test('creates channel for app', () async {
    // create app first
    final r = await server.post('/api/v1/apps', body: json.encode({'displayName': 'chApp'}), headers: {
      HttpHeaders.contentTypeHeader: 'application/json',
    });
    final created = json.decode(await r.readAsString()) as Map;
    final appId = created['id'] as String;

    final chResp = await server.post('/api/v1/apps/$appId/channels', body: json.encode({'channel': 'stable'}), headers: {
      HttpHeaders.contentTypeHeader: 'application/json',
    });
    expect(chResp.statusCode, 200);
    final ch = json.decode(await chResp.readAsString()) as Map;
    expect(ch['name'], 'stable');
  });

  test('creates a release and upload artifact', () async {
    final r = await server.post('/api/v1/apps', body: json.encode({'displayName': 'releaseApp'}), headers: {
      HttpHeaders.contentTypeHeader: 'application/json',
    });
    final created = json.decode(await r.readAsString()) as Map;
    final appId = created['id'] as String;

    final relResp = await server.post('/api/v1/apps/$appId/releases');
    expect(relResp.statusCode, 201);
    final release = json.decode(await relResp.readAsString()) as Map;
    final releaseId = release['id'].toString();

    final artResp = await server.post('/api/v1/apps/$appId/releases/$releaseId/artifacts?platform=android&arch=aarch64');
    expect(artResp.statusCode, 201);
    final art = json.decode(await artResp.readAsString()) as Map;
    expect(art['platform'], 'android');
  });

  test('current user endpoint', () async {
    final resp = await server.get('/api/v1/user');
    expect(resp.statusCode, 200);
    final user = json.decode(await resp.readAsString()) as Map;
    expect(user['email'], 'dev@example.com');
  });
}