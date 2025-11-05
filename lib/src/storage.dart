import 'dart:collection';

import 'package:uuid/uuid.dart';
import 'models.dart';

final _uuid = Uuid();

class InMemoryStorage {
  final Map<String, App> apps = {};
  final Map<String, List<Channel>> channels = {};
  final Map<String, List<Release>> releases = {};
  final Map<int, List<Artifact>> artifacts = {};
  int _nextChannelId = 0;
  int _nextReleaseId = 1;
  int _nextArtifactId = 1;

  static final InMemoryStorage _singleton = InMemoryStorage._internal();
  factory InMemoryStorage() => _singleton;
  InMemoryStorage._internal();

  String createApp(String displayName, int organizationId) {
    final id = _uuid.v4();
    final app = App(id: id, displayName: displayName, organizationId: organizationId);
    apps[id] = app;
    return id;
  }

  List<App> listApps() => apps.values.toList();

  bool deleteApp(String id) => apps.remove(id) != null;

  Channel createChannel(String appId, String name) {
    final ch = Channel(id: _nextChannelId++, appId: appId, name: name);
    channels.putIfAbsent(appId, () => []).add(ch);
    return ch;
  }

  Release createRelease(String appId) {
    final r = Release(id: _nextReleaseId++, appId: appId, status: 'draft');
    releases.putIfAbsent(appId, () => []).add(r);
    return r;
  }

  List<Release> listReleases(String appId) => releases[appId] ?? [];

  Release? getRelease(String appId, int releaseId) {
    return (releases[appId] ?? []).firstWhere((r) => r.id == releaseId, orElse: () => null as Release);
  }

  Release? updateRelease(String appId, int releaseId, String? status) {
    final list = releases[appId];
    if (list == null) return null;
    final idx = list.indexWhere((r) => r.id == releaseId);
    if (idx == -1) return null;
    final r = list[idx];
    final updated = Release(id: r.id, appId: r.appId, status: status ?? r.status);
    list[idx] = updated;
    return updated;
  }

  Artifact createArtifact(int releaseId, String arch, String platform, String url) {
    final a = Artifact(id: _nextArtifactId++, releaseId: releaseId, arch: arch, platform: platform, url: url);
    artifacts.putIfAbsent(releaseId, () => []).add(a);
    return a;
  }

  List<Artifact> listArtifacts(int releaseId) => artifacts[releaseId] ?? [];

  // Patches - simple stub: return empty list
  List<Map<String, dynamic>> listPatches(int releaseId) => [];
}

final storage = InMemoryStorage();