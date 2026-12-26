

import '../enums/resource_type.dart';

/// 资源下载状态
enum ResourceStatus {
  /// 下载中
  downloading(0),
  /// 已完成
  completed(1),
  /// 下载失败
  failed(2);

  final int value;
  const ResourceStatus(this.value);

  static ResourceStatus fromValue(int value) {
    return ResourceStatus.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ResourceStatus.completed,
    );
  }
}

/// 缓存资源数据模型
class CachedResource {
  /// 数据库 ID
  final int? id;

  /// 资源唯一标识（从 URL 文件名提取）
  final String key;

  /// 文件内容 MD5
  final String? md5;

  /// 资源类型
  final ResourceType resourceType;

  /// 资源文件路径
  final String? filePath;

  /// 文件扩展名
  final String fileExtension;

  /// 文件大小 (bytes)
  final int fileSize;

  /// 创建时间戳 (秒)
  final int createdAt;

  /// 最后访问时间戳 (秒)
  final int lastAccessAt;

  /// 扩展字段 (JSON)
  final String? extra;

  /// 下载状态
  final ResourceStatus status;

  /// 下载开始时间戳 (秒)，用于超时判断
  final int? downloadStartedAt;

  const CachedResource({
    this.id,
    required this.key,
    this.md5,
    required this.resourceType,
    required this.filePath,
    required this.fileExtension,
    required this.fileSize,
    required this.createdAt,
    required this.lastAccessAt,
    this.extra,
    this.status = ResourceStatus.completed,
    this.downloadStartedAt,
  });

  /// 从数据库 Map 创建
  factory CachedResource.fromMap(Map<String, dynamic> map) {
    return CachedResource(
      id: map['id'] as int?,
      key: map['key'] as String,
      md5: map['md5'] as String?,
      resourceType: ResourceType.fromValue(map['resource_type'] as int),
      filePath: map['file_path'] as String?,
      fileExtension: map['file_extension'] as String,
      fileSize: map['file_size'] as int,
      createdAt: map['created_at'] as int,
      lastAccessAt: map['last_access_at'] as int,
      extra: map['extra'] as String?,
      status: ResourceStatus.fromValue(map['status'] as int? ?? 1),
      downloadStartedAt: map['download_started_at'] as int?,
    );
  }

  /// 转换为数据库 Map
  Map<String, dynamic> toMap() {
    return {
      if (id != null) 'id': id,
      'key': key,
      'md5': md5,
      'resource_type': resourceType.value,
      'file_path': filePath,
      'file_extension': fileExtension,
      'file_size': fileSize,
      'created_at': createdAt,
      'last_access_at': lastAccessAt,
      'extra': extra,
      'status': status.value,
      'download_started_at': downloadStartedAt,
    };
  }

  /// 检查是否过期
  bool isExpired(int expireSeconds) {
    final now = DateTime.now().millisecondsSinceEpoch ~/ 1000;
    return (now - createdAt) > expireSeconds;
  }

  CachedResource copyWith({
    int? id,
    String? key,
    String? md5,
    ResourceType? resourceType,
    String? filePath,
    String? fileExtension,
    int? fileSize,
    int? createdAt,
    int? lastAccessAt,
    String? extra,
    ResourceStatus? status,
    int? downloadStartedAt,
  }) {
    return CachedResource(
      id: id ?? this.id,
      key: key ?? this.key,
      md5: md5 ?? this.md5,
      resourceType: resourceType ?? this.resourceType,
      filePath: filePath ?? this.filePath,
      fileExtension: fileExtension ?? this.fileExtension,
      fileSize: fileSize ?? this.fileSize,
      createdAt: createdAt ?? this.createdAt,
      lastAccessAt: lastAccessAt ?? this.lastAccessAt,
      extra: extra ?? this.extra,
      status: status ?? this.status,
      downloadStartedAt: downloadStartedAt ?? this.downloadStartedAt,
    );
  }

  @override
  String toString() {
    return 'CachedResource(key: $key, type: $resourceType, size: $fileSize, md5: $md5, status: $status)';
  }
}
