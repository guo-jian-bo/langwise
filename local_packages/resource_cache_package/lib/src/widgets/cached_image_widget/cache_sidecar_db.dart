import 'dart:async';
import 'dart:io';
import 'dart:isolate';

import 'package:sqlite3/sqlite3.dart' as sqlite;

import '../../enums/resource_type.dart';
import '../../models/cached_resource.dart';

class CacheSidecarDb {
  CacheSidecarDb({
    required this.dbPath,
  });

  final String dbPath;
  Isolate? _isolate;
  SendPort? _sendPort;
  ReceivePort? _receivePort;
  Future<void>? _openFuture;
  bool _receivePortListening = false;
  final Map<int, Completer<Object?>> _pending = {};
  var _nextId = 0;

  bool get isOpen => _sendPort != null;
  String get tableName => 'resource_cache';

  Future<void> open() async {
    if (isOpen) return;
    final existing = _openFuture;
    if (existing != null) return existing;

    final completer = Completer<void>();
    _openFuture = completer.future;

    try {
      _receivePort ??= ReceivePort();
      final ready = Completer<SendPort>();

      if (!_receivePortListening) {
        _receivePortListening = true;
        _receivePort!.listen((message) {
          if (message is SendPort) {
            if (!ready.isCompleted) {
              ready.complete(message);
            }
            return;
          }
          if (message is Map) {
            final id = message['id'];
            if (id is! int) return;
            final pendingCompleter = _pending.remove(id);
            if (pendingCompleter == null) return;
            if (message.containsKey('error')) {
              pendingCompleter.completeError(message['error'] ?? 'unknown');
            } else {
              pendingCompleter.complete(message['result']);
            }
          }
        });
      }

      await File(dbPath).parent.create(recursive: true);
      _isolate = await Isolate.spawn(
        _dbWorkerMain,
        _DbWorkerInit(
          dbPath: dbPath,
          replyTo: _receivePort!.sendPort,
        ),
        debugName: 'CacheSidecarDbWorker',
      );

      _sendPort = await ready.future;
      completer.complete();
    } catch (e, s) {
      _openFuture = null;
      completer.completeError(e, s);
      rethrow;
    }
  }

  Future<void> close() async {
    final sendPort = _sendPort;
    if (sendPort != null) {
      try {
        sendPort.send({'method': 'close'});
      } catch (_) {}
    }
    for (final c in _pending.values) {
      if (!c.isCompleted) {
        c.completeError('closed');
      }
    }
    _pending.clear();
    _sendPort = null;
    _receivePort?.close();
    _receivePort = null;
    _receivePortListening = false;
    _isolate?.kill(priority: Isolate.immediate);
    _isolate = null;
    _openFuture = null;
  }

  Future<void> upsertDownloading({
    required String key,
    required ResourceType type,
    required String extension,
    required String url,
  }) async {
    await open();
    await _callVoid('upsertDownloading', {
      'key': key,
      'resourceType': type.value,
      'extension': extension,
      'url': url,
    });
  }

  Future<void> upsertCompleted({
    required String key,
    required ResourceType type,
    required String extension,
    required String url,
    required String filePath,
    required int fileSize,
    String? md5Value,
  }) async {
    await open();
    await _callVoid('upsertCompleted', {
      'key': key,
      'md5': md5Value,
      'resourceType': type.value,
      'filePath': filePath,
      'extension': extension,
      'fileSize': fileSize,
      'url': url,
    });
  }

  Future<void> upsertFailed({
    required String key,
  }) async {
    await open();
    await _callVoid('upsertFailed', {'key': key});
  }

  Future<void> updateLastAccess(String key) async {
    await open();
    await _callVoid('updateLastAccess', {'key': key});
  }

  Future<void> updateMd5(String key, String md5Value) async {
    await open();
    await _callVoid('updateMd5', {'key': key, 'md5': md5Value});
  }

  Future<void> delete(String key) async {
    await open();
    await _callVoid('delete', {'key': key});
  }

  Future<void> clearAll() async {
    await open();
    await _callVoid('clearAll', const {});
  }

  Future<void> clearByType(ResourceType type) async {
    await open();
    await _callVoid('clearByType', {'resourceType': type.value});
  }

  Future<int> getAllTotalSize() async {
    await open();
    final value = await _call('getAllTotalSize', const {});
    return (value is int) ? value : 0;
  }

  Future<int> getTotalSize(ResourceType type) async {
    await open();
    final value = await _call('getTotalSize', {'resourceType': type.value});
    return (value is int) ? value : 0;
  }

  Future<void> pruneMissingFiles({required int limit}) async {
    await open();
    await _callVoid('pruneMissingFiles', {'limit': limit});
  }

  Future<CachedResource?> queryByKey(String key) async {
    await open();
    final value = await _call('queryByKey', {'key': key});
    if (value is Map) {
      return CachedResource.fromMap(value.cast<String, dynamic>());
    }
    return null;
  }

  Future<List<CachedResource>> queryByType(ResourceType type) async {
    await open();
    final value = await _call('queryByType', {'resourceType': type.value});
    if (value is List) {
      return value
          .whereType<Map>()
          .map((m) => CachedResource.fromMap(m.cast<String, dynamic>()))
          .toList();
    }
    return const [];
  }

  Future<Object?> _call(String method, Map<String, Object?> args) {
    final sendPort = _sendPort;
    if (sendPort == null) {
      return Future.error(StateError('CacheSidecarDb not open'));
    }
    final id = _nextId++;
    final completer = Completer<Object?>();
    _pending[id] = completer;
    sendPort.send({
      'id': id,
      'method': method,
      'args': args,
    });
    return completer.future;
  }

  Future<void> _callVoid(String method, Map<String, Object?> args) async {
    await _call(method, args);
  }
}

class _DbWorkerInit {
  _DbWorkerInit({
    required this.dbPath,
    required this.replyTo,
  });

  final String dbPath;
  final SendPort replyTo;
}

Future<void> _dbWorkerMain(_DbWorkerInit init) async {
  final receivePort = ReceivePort();
  init.replyTo.send(receivePort.sendPort);

  sqlite.Database? db;
  try {
    db = sqlite.sqlite3.open(init.dbPath);
    try {
      db.execute('PRAGMA journal_mode=WAL;');
    } catch (_) {}
    try {
      db.execute('PRAGMA synchronous=NORMAL;');
    } catch (_) {}
    try {
      db.execute('PRAGMA busy_timeout=5000;');
    } catch (_) {}

    const tableName = 'resource_cache';
    db.execute('''
      CREATE TABLE IF NOT EXISTS $tableName (
        id INTEGER PRIMARY KEY AUTOINCREMENT,
        key TEXT NOT NULL UNIQUE,
        md5 TEXT,
        resource_type INTEGER NOT NULL,
        file_path TEXT,
        file_extension TEXT NOT NULL,
        file_size INTEGER NOT NULL,
        created_at INTEGER NOT NULL,
        last_access_at INTEGER NOT NULL,
        extra TEXT,
        status INTEGER NOT NULL DEFAULT 1,
        download_started_at INTEGER
      )
    ''');
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_resource_type ON $tableName(resource_type)',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_last_access ON $tableName(last_access_at)',
    );
    db.execute(
      'CREATE INDEX IF NOT EXISTS idx_status ON $tableName(status)',
    );
  } catch (_) {
    db?.dispose();
    db = null;
  }

  Future<void> execWithRetry(void Function() action) async {
    var attempt = 0;
    while (true) {
      try {
        action();
        return;
      } on sqlite.SqliteException catch (e) {
        if (e.resultCode != 5 || attempt >= 6) {
          rethrow;
        }
        attempt++;
        await Future.delayed(Duration(milliseconds: 25 * attempt));
      }
    }
  }

  Future<sqlite.ResultSet> selectWithRetry(String sql, [List<Object?> params = const []]) async {
    var attempt = 0;
    while (true) {
      try {
        return db!.select(sql, params);
      } on sqlite.SqliteException catch (e) {
        if (e.resultCode != 5 || attempt >= 6) {
          rethrow;
        }
        attempt++;
        await Future.delayed(Duration(milliseconds: 25 * attempt));
      }
    }
  }

  Map<String, Object?> rowToMap(sqlite.Row row) {
    return <String, Object?>{
      'id': row['id'],
      'key': row['key'],
      'md5': row['md5'],
      'resource_type': row['resource_type'],
      'file_path': row['file_path'],
      'file_extension': row['file_extension'],
      'file_size': row['file_size'],
      'created_at': row['created_at'],
      'last_access_at': row['last_access_at'],
      'extra': row['extra'],
      'status': row['status'],
      'download_started_at': row['download_started_at'],
    };
  }

  await for (final message in receivePort) {
    if (message is! Map) continue;

    final method = message['method'];
    if (method == 'close') {
      try {
        db?.dispose();
      } catch (_) {}
      db = null;
      receivePort.close();
      return;
    }

    final id = message['id'];
    if (id is! int) continue;
    final args = (message['args'] is Map) ? (message['args'] as Map) : const <String, Object?>{};

    if (db == null) {
      init.replyTo.send({'id': id, 'error': 'db not available'});
      continue;
    }

    try {
      const tableName = 'resource_cache';
      switch (method) {
        case 'upsertDownloading':
          {
            final key = args['key'] as String;
            final resourceType = args['resourceType'] as int;
            final extension = args['extension'] as String;
            final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            await execWithRetry(() {
              db!.execute('''
                INSERT INTO $tableName (
                  key, md5, resource_type, file_path, file_extension, file_size,
                  created_at, last_access_at, extra, status, download_started_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(key) DO UPDATE SET
                  resource_type = excluded.resource_type,
                  file_extension = excluded.file_extension,
                  last_access_at = excluded.last_access_at,
                  status = excluded.status,
                  download_started_at = excluded.download_started_at
              ''', [
                key,
                null,
                resourceType,
                null,
                extension,
                0,
                now,
                now,
                null,
                0,
                now,
              ]);
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'upsertCompleted':
          {
            final key = args['key'] as String;
            final resourceType = args['resourceType'] as int;
            final filePath = args['filePath'] as String;
            final extension = args['extension'] as String;
            final fileSize = args['fileSize'] as int;
            final md5Value = args['md5'] as String?;
            final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            await execWithRetry(() {
              db!.execute('''
                INSERT INTO $tableName (
                  key, md5, resource_type, file_path, file_extension, file_size,
                  created_at, last_access_at, extra, status, download_started_at
                ) VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?, ?, ?)
                ON CONFLICT(key) DO UPDATE SET
                  md5 = excluded.md5,
                  resource_type = excluded.resource_type,
                  file_path = excluded.file_path,
                  file_extension = excluded.file_extension,
                  file_size = excluded.file_size,
                  last_access_at = excluded.last_access_at,
                  status = excluded.status,
                  download_started_at = COALESCE(download_started_at, excluded.download_started_at)
              ''', [
                key,
                md5Value,
                resourceType,
                filePath,
                extension,
                fileSize,
                now,
                now,
                null,
                1,
                now,
              ]);
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'upsertFailed':
          {
            final key = args['key'] as String;
            await execWithRetry(() {
              db!.execute('''
                UPDATE $tableName SET
                  status = ?,
                  download_started_at = NULL
                WHERE key = ?
              ''', [2, key]);
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'updateLastAccess':
          {
            final key = args['key'] as String;
            final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
            await execWithRetry(() {
              db!.execute(
                'UPDATE $tableName SET last_access_at = ? WHERE key = ?',
                [now, key],
              );
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'updateMd5':
          {
            final key = args['key'] as String;
            final md5Value = args['md5'] as String;
            await execWithRetry(() {
              db!.execute(
                'UPDATE $tableName SET md5 = ? WHERE key = ?',
                [md5Value, key],
              );
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'delete':
          {
            final key = args['key'] as String;
            await execWithRetry(() {
              db!.execute('DELETE FROM $tableName WHERE key = ?', [key]);
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'clearAll':
          {
            await execWithRetry(() {
              db!.execute('DELETE FROM $tableName');
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'clearByType':
          {
            final resourceType = args['resourceType'] as int;
            await execWithRetry(() {
              db!.execute('DELETE FROM $tableName WHERE resource_type = ?', [resourceType]);
            });
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'getAllTotalSize':
          {
            final result =
                await selectWithRetry('SELECT COALESCE(SUM(file_size), 0) AS total FROM $tableName');
            init.replyTo.send({'id': id, 'result': result.first['total'] as int});
            break;
          }
        case 'getTotalSize':
          {
            final resourceType = args['resourceType'] as int;
            final result = await selectWithRetry(
              'SELECT COALESCE(SUM(file_size), 0) AS total FROM $tableName WHERE resource_type = ?',
              [resourceType],
            );
            init.replyTo.send({'id': id, 'result': result.first['total'] as int});
            break;
          }
        case 'pruneMissingFiles':
          {
            final limit = args['limit'] as int;
            final rows = await selectWithRetry(
              'SELECT key, file_path FROM $tableName ORDER BY last_access_at ASC LIMIT ?',
              [limit],
            );
            final keysToDelete = <String>[];
            for (final row in rows) {
              final filePath = row['file_path'] as String?;
              if (filePath == null || filePath.isEmpty) continue;
              if (!File(filePath).existsSync()) {
                keysToDelete.add(row['key'] as String);
              }
            }
            if (keysToDelete.isNotEmpty) {
              final placeholders = List.filled(keysToDelete.length, '?').join(',');
              await execWithRetry(() {
                db!.execute('DELETE FROM $tableName WHERE key IN ($placeholders)', keysToDelete);
              });
            }
            init.replyTo.send({'id': id, 'result': true});
            break;
          }
        case 'queryByKey':
          {
            final key = args['key'] as String;
            final result = await selectWithRetry('SELECT * FROM $tableName WHERE key = ?', [key]);
            if (result.isEmpty) {
              init.replyTo.send({'id': id, 'result': null});
            } else {
              init.replyTo.send({'id': id, 'result': rowToMap(result.first)});
            }
            break;
          }
        case 'queryByType':
          {
            final resourceType = args['resourceType'] as int;
            final result =
                await selectWithRetry('SELECT * FROM $tableName WHERE resource_type = ?', [resourceType]);
            init.replyTo.send({
              'id': id,
              'result': result.map((row) => rowToMap(row)).toList(),
            });
            break;
          }
        default:
          init.replyTo.send({'id': id, 'error': 'unknown method: $method'});
      }
    } catch (e) {
      init.replyTo.send({'id': id, 'error': e.toString()});
    }
  }
}
