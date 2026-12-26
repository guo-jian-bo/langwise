

/// 资源类型枚举
enum ResourceType {
  image(0, 'images'),
  audio(1, 'audios'),
  video(2, 'videos'),
  other(3, 'others');

  final int value;
  final String folderName;

  const ResourceType(this.value, this.folderName);

  static ResourceType fromValue(int value) {
    return ResourceType.values.firstWhere(
      (e) => e.value == value,
      orElse: () => ResourceType.other,
    );
  }
}
