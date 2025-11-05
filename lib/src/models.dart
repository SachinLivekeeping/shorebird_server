// Simple models used by the in-memory server. Minimal fields to be compatible
// with the code push client tests.

class App {
  final String id;
  final String displayName;
  final int organizationId;
  App({
    required this.id,
    required this.displayName,
    required this.organizationId,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'organizationId': organizationId,
      };
}

class Channel {
  final int id;
  final String appId;
  final String name;
  Channel({required this.id, required this.appId, required this.name});

  Map<String, dynamic> toJson() => {
        'id': id,
        'appId': appId,
        'name': name,
      };
}

class Release {
  final int id;
  final String appId;
  final String? status;
  Release({required this.id, required this.appId, this.status});

  Map<String, dynamic> toJson() => {
        'id': id,
        'appId': appId,
        'status': status,
      };
}

class Artifact {
  final int id;
  final int releaseId;
  final String arch;
  final String platform;
  final String url;
  Artifact({
    required this.id,
    required this.releaseId,
    required this.arch,
    required this.platform,
    required this.url,
  });

  Map<String, dynamic> toJson() => {
        'id': id,
        'releaseId': releaseId,
        'arch': arch,
        'platform': platform,
        'url': url,
      };
}