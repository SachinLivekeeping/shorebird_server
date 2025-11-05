import 'dart:io';

import 'package:shorebird_self_host_server/shorebird_server.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;

Future<void> main() async {
  final ip = InternetAddress.anyIPv6;
  final port = int.parse(Platform.environment['PORT'] ?? '8080');
  final handler = createHandler();
  final server = await shelf_io.serve(handler, ip, port);
  server.autoCompress = true;
  print('Shorebird self-host server listening on ${server.address.address}:${server.port}');
}