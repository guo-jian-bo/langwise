enum PlayerTimingEnum{
  /// 15分钟后自动暂停
  minutes15("15分钟后"),
  /// 30分钟后自动暂停
  minutes30("30分钟后"),
  /// 60分钟后自动暂停
  minutes60("60分钟后"),
  ///播放完当前自动暂停
  complete("播完当前"),
  /// 播完2首
  complete2("播完2首"),
  /// 播完3首
  complete3("播完3首"),
  /// 关闭倒计时
  close("关闭倒计时");

  const PlayerTimingEnum(this.name);
  final String name;
}