class HttpEnv {
  // product('pro', 'https://vcourse.benewtech.cn/'),
  // dev('dev', 'https://gateway-demo.benewtech.cn/');

  final String name;
  final String host;
  final String appId;
  final String appSecret;

  const HttpEnv(this.name, this.host, this.appId, this.appSecret);

  @override
  String toString() {
    return "HttpEnv:{"
        "name:$name,\n"
        "host:$host,\n"
        "appId:$appId,\n"
        "appSecret:$appSecret,\n"
    "}";
  }
}
