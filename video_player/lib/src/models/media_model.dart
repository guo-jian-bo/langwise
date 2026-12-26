class MediaModel{
  /// 资源路径
  final String resource;
  /// 名称
  final String? title;
  /// 额外的可选用户数据
  final Map<String, dynamic>? extras;
  /// HTTP headers
  final Map<String, String>? httpHeaders;
  /// 起始位置
  final Duration? start;
  /// 结束位置
  final Duration? end;

  MediaModel({
    required this.resource,
    this.title,
    this.extras,
    this.httpHeaders,
    this.start,
    this.end,
  });
}