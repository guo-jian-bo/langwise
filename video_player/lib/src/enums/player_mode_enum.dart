
enum PlayerModeEnum{
  /// 单曲播放
  single("single", "单曲播放", "assets/svg/icon_single_play.svg"),
  /// 列表播放
  list("list", "列表播放", "assets/svg/icon_list_loop.svg"),
  /// 随机播放
  random("random", "随机播放", "assets/svg/icon_shuffle_play.svg"),
  /// 单曲循环
  singleLoop("singleLoop", "单曲循环", "assets/svg/icon_single_song_repeat.svg"),
  /// 倒序播放
  reverse("reverse", "倒序播放", "assets/svg/icon_list_loop.svg"),
  /// 顺序播放
  order("order", "顺序播放", "assets/svg/icon_list_loop.svg");

  const PlayerModeEnum(this.value, this.title, this.icon);
  final String value;
  final String title;
  final String icon;

  /// 根据key转换
  factory PlayerModeEnum.fromRawValue(String value) {
    return values.firstWhere(
      (element) => element.value == value,
      orElse: () => PlayerModeEnum.list,
    );
  }

}