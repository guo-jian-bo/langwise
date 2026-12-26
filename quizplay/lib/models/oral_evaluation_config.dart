class OralEvaluationConfig{

  /// 评测通过的分数
  final double passScore;
    /// 评测年龄
  final int age;
    /// 评测code dictDialect 评测的音频文件方言 en_br就是我们的UK en_us就是我们的US
  final String dictDialect;

  /// 评测appkey
  final String appkey;
  /// 评测secretkey
  final String secretkey;
  /// 评测userid
  final String userid; 
  /// 评测wordCoreType
  final String wordCoreType;
  /// 评测url
  final String url;
  /// 评测sentCoreType
  final String sentCoreType;
  /// 评测wsUrl
  final String wsUrl;

  /// 是否判断分数 默认不判断分数 无聊结果怎么样都会显示结果 如果是等级评测设置为true
  final bool isJudgeScore;

  /// 评测完成不显示结果自动结束 只有正确的时候触发 并且 isJudgeScore为true的时候触发
  final bool hideResultAutoEnd;

  const OralEvaluationConfig({
    this.passScore = 75,
    this.age = 12,
    this.dictDialect = "en_us",
    this.appkey = "",
    this.secretkey = "",
    this.userid = "TimelyWise",
    this.wordCoreType = "word.eval",
    this.url = "http://api.stkouyu.com:8080/",
    this.sentCoreType = "sent.eval",
    this.wsUrl = "ws://api.stkouyu.com:8080/",
    this.hideResultAutoEnd = false,
    this.isJudgeScore = false,
  });

}