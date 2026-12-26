import 'dart:async';
import 'dart:io';

import 'package:cached_network_image_ce/cached_network_image.dart';
import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:file/file.dart' as package_file;
import 'package:sqlite3_flutter_libs/sqlite3_flutter_libs.dart';

import '../../enums/resource_type.dart';
import '../../models/cached_resource.dart';
import 'cache_sidecar_db.dart';

typedef DownloadProgressCallback = void Function(int received, int total);

class ResourceCacheManager {
  ResourceCacheManager._();

  static final ResourceCacheManager instance = ResourceCacheManager._();

  final _lock = _SimpleLock();
  final _lastAccessThrottler = _LastAccessThrottler();

  bool _initialized = false;
  Future<void>? _initFuture;
  String? _basePath;
  CacheSidecarDb? _sidecarDb;

  DefaultCacheManager? _defaultCacheManager;
  BaseCacheManager? _instrumentedImageCacheManager;

  bool get isInitialized => _initialized;

  BaseCacheManager get cacheManager =>
      _instrumentedImageCacheManager ?? DefaultCacheManager();

  String get basePath {
    final p = _basePath;
    if (p == null || p.isEmpty) {
      throw StateError('CacheResourceManager not initialized');
    }
    return p;
  }

  /// 初始化缓存管理器
  /// [basePath] 缓存基础路径
  /// [dbPath] 数据库路径
  /// [dbFileName] 数据库文件名
  /// [stalePeriod] 过期时间
  /// [maxNrOfCacheObjects] 最大缓存数量
  /// [connectionParameters] 数据库连接参数
  Future<void> init({
    required String basePath,
    String? dbPath,
    String dbFileName = 'cache.db',
    Duration stalePeriod = const Duration(days: 7),
    int maxNrOfCacheObjects = 1000,
    ConnectionParameters? connectionParameters,
  }) async {
    if (_initialized) return;

    _initFuture ??= () async {
      final resolvedDbPath = (dbPath != null && dbPath.isNotEmpty)
          ? dbPath
          : '$basePath/$dbFileName';

      _basePath = basePath;
      _sidecarDb = CacheSidecarDb(dbPath: resolvedDbPath);

      final created = Function.apply(
        DefaultCacheManager.new,
        const [],
        <Symbol, Object?>{
          #stalePeriod: stalePeriod,
          #maxNrOfCacheObjects: maxNrOfCacheObjects,
          #connectionParameters: connectionParameters,
          if (!kIsWeb) #cacheDirectoryProvider: () async => Directory(basePath),
        },
      );
      final defaultManager = created as DefaultCacheManager;
      _defaultCacheManager = defaultManager;
      _instrumentedImageCacheManager = _InstrumentedCacheManager(
        resourceType: ResourceType.image,
        inner: defaultManager,
        sidecarDb: _sidecarDb!,
      );

      _initialized = true;

      if (!kIsWeb && (Platform.isAndroid || Platform.isIOS)) {
        await applyWorkaroundToOpenSqlite3OnOldAndroidVersions();
      }

      await Directory(basePath).create(recursive: true);
      await _sidecarDb!.open();
    }();

    return _initFuture!;
  }

  Future<void> close() async {
    if (!_initialized) return;
    await _lock.synchronized(() async {
      if (!_initialized) return;
      try {
        await _defaultCacheManager?.dispose();
      } catch (_) {}
      _defaultCacheManager = null;
      _instrumentedImageCacheManager = null;
      _initFuture = null;

      try {
        await _sidecarDb?.close();
      } catch (_) {}
      _sidecarDb = null;
      _basePath = null;
      _initialized = false;
    });
  }

  Future<void> touch(String key, ResourceType type) async {
    if (!_initialized) return;
    final normalizedKey = _normalizeKey(key);
    if (normalizedKey.isEmpty) return;
    if (!_lastAccessThrottler.shouldUpdate(normalizedKey)) return;
    try {
      await _sidecarDb?.updateLastAccess(normalizedKey);
    } catch (_) {}
  }

  String extractKey(String url, {bool keepExtension = false}) {
    if (url.isEmpty) return '';
    final uri = Uri.tryParse(url);
    if (uri == null || uri.pathSegments.isEmpty) return '';
    final fileName = uri.pathSegments.last;
    if (keepExtension) return fileName;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0) return fileName.substring(0, dotIndex);
    return fileName;
  }

  String _normalizeKey(String key) {
    if (key.isEmpty) return '';
    final dotIndex = key.lastIndexOf('.');
    if (dotIndex > 0) return key.substring(0, dotIndex);
    return key;
  }

  String extractExtension(String fileNameOrKey) {
    final dotIndex = fileNameOrKey.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileNameOrKey.length - 1) {
      return fileNameOrKey.substring(dotIndex + 1).toLowerCase();
    }
    return '';
  }

  String extractExtensionFromUrl(String url) {
    final uri = Uri.tryParse(url);
    final fileName = (uri != null && uri.pathSegments.isNotEmpty)
        ? uri.pathSegments.last
        : '';
    return extractExtension(fileName);
  }

  Future<File?> get(String key, ResourceType type) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final normalizedKey = _normalizeKey(key);
    final info = await _defaultCacheManager!.getFileFromCache(normalizedKey);
    if (info == null) return null;
    if (!await File(info.file.path).exists()) return null;
    if (_lastAccessThrottler.shouldUpdate(normalizedKey)) {
      unawaited(_sidecarDb!.updateLastAccess(normalizedKey).catchError((_) {}));
    }
    return File(info.file.path);
  }

  Future<File> download(
    String url,
    ResourceType type, {
    String? key,
    DownloadProgressCallback? onProgress,
    Map<String, String>? headers,
  }) async {
    final cacheKey = _normalizeKey(key ?? extractKey(url));
    if (_initialized) {
      try {
        await _defaultCacheManager?.removeFile(cacheKey);
      } catch (_) {}
      try {
        await _sidecarDb?.delete(cacheKey);
      } catch (_) {}
    }
    return getOrDownload(
      url,
      type,
      cacheKey: cacheKey,
      headers: headers,
      onProgress: onProgress,
    );
  }

  Future<File> getOrDownload(
    String url,
    ResourceType type, {
    String? cacheKey,
    Map<String, String>? headers,
    DownloadProgressCallback? onProgress,
  }) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final key = _normalizeKey(cacheKey ?? extractKey(url));
    if (key.isEmpty) {
      throw ArgumentError('Invalid cacheKey');
    }

    final manager = _defaultCacheManager!;
    FileInfo? finalInfo;
    var hasMarkedDownloading = false;

    try {
      await for (final event in manager.getFileStream(
        url,
        key: key,
        headers: headers,
        withProgress: onProgress != null,
      )) {
        if (event is DownloadProgress) {
          if (!hasMarkedDownloading) {
            hasMarkedDownloading = true;
            unawaited(_sidecarDb!
                .upsertDownloading(
                  key: key,
                  type: type,
                  extension: _extractExtensionFromUrl(url),
                  url: url,
                )
                .catchError((_) {}));
          }
          final total = event.totalSize ?? -1;
          onProgress?.call(event.downloaded, total);
        } else if (event is FileInfo) {
          finalInfo = event;
        }
      }
    } catch (_) {
      unawaited(_sidecarDb!.upsertFailed(key: key).catchError((_) {}));
      rethrow;
    }

    final info = finalInfo;
    if (info == null) {
      throw StateError('No FileInfo received for $url');
    }

    var fileSize = 0;
    try {
      fileSize = await File(info.file.path).length();
    } catch (_) {
      fileSize = 0;
    }
    unawaited(_sidecarDb!
        .upsertCompleted(
          key: key,
          type: type,
          extension: _extractExtensionFromUrl(url),
          url: url,
          filePath: info.file.path,
          fileSize: fileSize,
        )
        .catchError((_) {}));

    if (_lastAccessThrottler.shouldUpdate(key)) {
      unawaited(_sidecarDb!.updateLastAccess(key).catchError((_) {}));
    }

    unawaited(() async {
      final md5Value = await _computeFileMd5(info.file.path);
      if (md5Value == null || md5Value.isEmpty) return;
      await _sidecarDb!.updateMd5(key, md5Value);
    }()
        .catchError((_) {}));

    return File(info.file.path);
  }

  Future<File> cacheBytes(
    String key,
    ResourceType type,
    List<int> bytes, {
    String? extension,
  }) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final normalizedKey = _normalizeKey(key);
    final ext = extension ?? extractExtension(key);
    final file = await _defaultCacheManager!.putFile(
      normalizedKey,
      bytes,
      key: normalizedKey,
      fileExtension: ext.isEmpty ? 'file' : ext,
    );
    final info = await _defaultCacheManager!.getFileFromCache(normalizedKey);
    if (info != null) {
      await _sidecarDb!.upsertCompleted(
        key: normalizedKey,
        type: type,
        extension: ext,
        url: normalizedKey,
        filePath: info.file.path,
        fileSize: await File(info.file.path).length(),
      );
      unawaited(() async {
        final md5Value = await _computeFileMd5(info.file.path);
        if (md5Value == null || md5Value.isEmpty) return;
        await _sidecarDb!.updateMd5(normalizedKey, md5Value);
      }().catchError((_) {}));
    }
    return File(file.path);
  }

  Future<void> clearByType(ResourceType type) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final resources = await _sidecarDb!.queryByType(type);
    for (final r in resources) {
      try {
        await _defaultCacheManager!.removeFile(r.key);
      } catch (_) {}
      try {
        await _sidecarDb!.delete(r.key);
      } catch (_) {}
    }
    await _sidecarDb!.clearByType(type);
  }

  Future<void> clearAll() async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    await _defaultCacheManager!.emptyCache();
    await _sidecarDb!.clearAll();
  }

  Future<void> delete(String key, ResourceType type) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final normalizedKey = _normalizeKey(key);
    try {
      await _defaultCacheManager!.removeFile(normalizedKey);
    } catch (_) {}
    await _sidecarDb!.delete(normalizedKey);
  }

  Future<int> getAllCacheSizeBytes({bool pruneMissingFiles = true}) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    if (pruneMissingFiles) {
      await _sidecarDb!.pruneMissingFiles(limit: 200);
    }
    return _sidecarDb!.getAllTotalSize();
  }

  Future<int> getCacheSizeBytes(ResourceType type,
      {bool pruneMissingFiles = true}) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    if (pruneMissingFiles) {
      await _sidecarDb!.pruneMissingFiles(limit: 200);
    }
    return _sidecarDb!.getTotalSize(type);
  }

  Future<bool> isCached(String key, ResourceType type) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    final normalizedKey = _normalizeKey(key);
    final info = await _defaultCacheManager!.getFileFromCache(normalizedKey);
    if (info == null) return false;
    return File(info.file.path).exists();
  }

  Future<CachedResource?> getResourceInfo(String key) async {
    if (!_initialized) {
      throw StateError('CacheResourceManager not initialized');
    }
    return _sidecarDb!.queryByKey(_normalizeKey(key));
  }

  Future<File?> getByUrl(String url, ResourceType type) async {
    final key = extractKey(url);
    if (key.isEmpty) return null;
    return get(key, type);
  }

  Future<void> deleteByUrl(String url, ResourceType type) async {
    final key = extractKey(url);
    if (key.isEmpty) return;
    return delete(key, type);
  }

  Future<bool> isCachedByUrl(String url, ResourceType type) async {
    final key = extractKey(url);
    if (key.isEmpty) return false;
    return isCached(key, type);
  }

  Future<CachedResource?> getResourceInfoByUrl(String url) async {
    final key = extractKey(url);
    if (key.isEmpty) return null;
    return getResourceInfo(key);
  }

  Future<File> cacheBytesByUrl(
    String url,
    ResourceType type,
    List<int> bytes,
  ) async {
    final key = extractKey(url);
    if (key.isEmpty) {
      throw ArgumentError('Invalid URL');
    }
    final ext = extractExtensionFromUrl(url);
    return cacheBytes(key, type, bytes, extension: ext);
  }

  String _extractExtensionFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.pathSegments.isEmpty) return '';
    final fileName = uri.pathSegments.last;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      return fileName.substring(dotIndex + 1).toLowerCase();
    }
    return '';
  }

  Future<String?> _computeFileMd5(String filePath) async {
    try {
      final digest = await md5.bind(File(filePath).openRead()).first;
      return digest.toString();
    } catch (_) {
      return null;
    }
  }
}

class _InstrumentedCacheManager implements BaseCacheManager {
  _InstrumentedCacheManager({
    required this.resourceType,
    required this.inner,
    required this.sidecarDb,
  });

  final ResourceType resourceType;
  final BaseCacheManager inner;
  final CacheSidecarDb sidecarDb;
  final _lastAccessThrottler = _LastAccessThrottler();

  @override
  Stream<FileResponse> getFileStream(
    String url, {
    String? key,
    Map<String, String>? headers,
    bool withProgress = false,
  }) {
    final effectiveKey = key ?? url;
    final normalizedKey = _normalizeKey(effectiveKey);
    var hasMarkedDownloading = false;
    return (() async* {
      await for (final event in inner.getFileStream(
        url,
        key: normalizedKey,
        headers: headers,
        withProgress: withProgress,
      )) {
        if (event is DownloadProgress && !hasMarkedDownloading) {
          hasMarkedDownloading = true;
          unawaited(sidecarDb
              .upsertDownloading(
                key: normalizedKey,
                type: resourceType,
                extension: _extractExtensionFromUrl(url),
                url: url,
              )
              .catchError((_) {}));
        }
        if (event is FileInfo) {
          if (_lastAccessThrottler.shouldUpdate(normalizedKey)) {
            unawaited(
                sidecarDb.updateLastAccess(normalizedKey).catchError((_) {}));
          }
          unawaited(
              _writeCompleted(normalizedKey, url, event).catchError((_) {}));
        }
        yield event;
      }
    })();
  }

  @override
  Future<void> removeFile(String key) async {
    final normalizedKey = _normalizeKey(key);
    await inner.removeFile(normalizedKey);
    try {
      await sidecarDb.delete(normalizedKey);
    } catch (_) {}
  }

  @override
  Future<void> emptyCache() async {
    await inner.emptyCache();
    try {
      await sidecarDb.clearAll();
    } catch (_) {}
  }

  @override
  Future<void> dispose() => inner.dispose();

  @override
  Future<FileInfo?> getFileFromCache(String key,
      {bool ignoreMemCache = false}) async {
    final normalizedKey = _normalizeKey(key);
    final info = await inner.getFileFromCache(
      normalizedKey,
      ignoreMemCache: ignoreMemCache,
    );
    if (info != null) {
      if (_lastAccessThrottler.shouldUpdate(normalizedKey)) {
        unawaited(sidecarDb.updateLastAccess(normalizedKey).catchError((_) {}));
      }
      unawaited(
          _writeCompleted(normalizedKey, info.originalUrl, info).catchError((_) {}));
    }
    return info;
  }

  @override
  Future<package_file.File> putFile(
    String url,
    List<int> fileBytes, {
    String? key,
    String? eTag,
    Duration maxAge = const Duration(days: 30),
    String fileExtension = 'file',
  }) async {
    final effectiveKey = key ?? url;
    final normalizedKey = _normalizeKey(effectiveKey);
    final file = await inner.putFile(
      url,
      fileBytes,
      key: normalizedKey,
      eTag: eTag,
      maxAge: maxAge,
      fileExtension: fileExtension,
    );
    final info = await getFileFromCache(normalizedKey);
    if (info != null) {
      unawaited(_writeCompleted(normalizedKey, url, info).catchError((_) {}));
    }
    return file;
  }

  String _extractExtensionFromUrl(String url) {
    final uri = Uri.tryParse(url);
    if (uri == null || uri.pathSegments.isEmpty) return '';
    final fileName = uri.pathSegments.last;
    final dotIndex = fileName.lastIndexOf('.');
    if (dotIndex > 0 && dotIndex < fileName.length - 1) {
      return fileName.substring(dotIndex + 1).toLowerCase();
    }
    return '';
  }

  Future<void> _writeCompleted(
      String cacheKey, String url, FileInfo info) async {
    int fileSize = 0;
    try {
      fileSize = await File(info.file.path).length();
    } catch (_) {
      fileSize = 0;
    }
    try {
      await sidecarDb.upsertCompleted(
        key: cacheKey,
        type: resourceType,
        extension: _extractExtensionFromUrl(url),
        url: url,
        filePath: info.file.path,
        fileSize: fileSize,
      );
    } catch (_) {}

    unawaited(() async {
      final digest = await md5.bind(File(info.file.path).openRead()).first;
      final md5Value = digest.toString();
      if (md5Value.isEmpty) return;
      await sidecarDb.updateMd5(cacheKey, md5Value);
    }()
        .catchError((_) {}));
  }

  String _normalizeKey(String key) {
    if (key.isEmpty) return '';
    final dotIndex = key.lastIndexOf('.');
    if (dotIndex > 0) return key.substring(0, dotIndex);
    return key;
  }
}

class _SimpleLock {
  Completer<void>? _completer;

  Future<T> synchronized<T>(Future<T> Function() action) async {
    while (_completer != null) {
      await _completer!.future;
    }
    _completer = Completer<void>();
    try {
      return await action();
    } finally {
      final completer = _completer!;
      _completer = null;
      completer.complete();
    }
  }
}

class _LastAccessThrottler {
  final Map<String, int> _lastUpdateSeconds = {};

  bool shouldUpdate(String key, {int minIntervalSeconds = 5}) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    final last = _lastUpdateSeconds[key];
    if (last != null && (now - last) < minIntervalSeconds) {
      return false;
    }
    _lastUpdateSeconds[key] = now;
    return true;
  }
}
