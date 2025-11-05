import 'dart:io';
import 'package:postgres/postgres.dart';

class Db {
  final PostgreSQLConnection _connection;

  Db._(this._connection);

  static Future<Db> connectFromEnv() async {
    final uri = Platform.environment['DATABASE_URL'];
    if (uri != null && uri.isNotEmpty) {
      final parsed = Uri.parse(uri);
      final host = parsed.host;
      final port = parsed.port == 0 ? 5432 : parsed.port;
      final database = parsed.path.replaceFirst('/', '');
      final username = parsed.userInfo.split(':').first;
      final password = parsed.userInfo.contains(':') ? parsed.userInfo.split(':').last : '';
      final conn = PostgreSQLConnection(host, port, database, username: username, password: password);
      await conn.open();
      final db = Db._(conn);
      await db._ensureTables();
      return db;
    }

    final host = Platform.environment['DB_HOST'] ?? 'localhost';
    final port = int.parse(Platform.environment['DB_PORT'] ?? '5432');
    final dbName = Platform.environment['DB_NAME'] ?? 'shorebird';
    final user = Platform.environment['DB_USER'] ?? 'shorebird';
    final password = Platform.environment['DB_PASS'] ?? 'shorebird';
    final conn = PostgreSQLConnection(host, port, dbName, username: user, password: password);
    await conn.open();
    final db = Db._(conn);
    await db._ensureTables();
    return db;
  }

  Future<void> _ensureTables() async {
    await _connection.transaction((ctx) async {
      await ctx.execute('''
      CREATE TABLE IF NOT EXISTS apps (
        id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
        display_name TEXT NOT NULL,
        organization_id INTEGER NOT NULL,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
      );
      ''');
      await ctx.execute('''
      CREATE TABLE IF NOT EXISTS channels (
        id SERIAL PRIMARY KEY,
        app_id UUID REFERENCES apps(id) ON DELETE CASCADE,
        name TEXT NOT NULL
      );
      ''');
      await ctx.execute('''
      CREATE TABLE IF NOT EXISTS releases (
        id SERIAL PRIMARY KEY,
        app_id UUID REFERENCES apps(id) ON DELETE CASCADE,
        status TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
      );
      ''');
      await ctx.execute('''
      CREATE TABLE IF NOT EXISTS artifacts (
        id SERIAL PRIMARY KEY,
        release_id INTEGER REFERENCES releases(id) ON DELETE CASCADE,
        arch TEXT,
        platform TEXT,
        url TEXT,
        created_at TIMESTAMP WITH TIME ZONE DEFAULT now()
      );
      ''');
    });
  }

  Future<PostgreSQLResult> query(String sql, {Map<String, dynamic>? substitutionValues}) =>
      _connection.query(sql, substitutionValues: substitutionValues);

  Future<int> execute(String sql, {Map<String, dynamic>? substitutionValues}) =>
      _connection.execute(sql, substitutionValues: substitutionValues);
}