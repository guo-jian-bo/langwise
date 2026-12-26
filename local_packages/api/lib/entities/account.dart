class ResourceResponseEntity {
  final String? ossKey;
  final String? ossAccessKeyId;
  final String? signature;
  final String? host;
  final String? expire;
  final String? dir;
  final String? type;
  final String? policy;
  final String? url;

  ResourceResponseEntity(
      {this.ossKey, this.ossAccessKeyId, this.signature, this.host, this.expire, this.dir, this.type, this.policy, this.url});

  factory ResourceResponseEntity.fromJson(Map<String, dynamic> json) => ResourceResponseEntity(
      ossKey: json["ossKey"],
      ossAccessKeyId: json["ossAccessKeyId"],
      signature: json["signature"],
      host: json["host"],
      expire: json["expire"],
      dir: json["dir"],
      type: json["type"],
      policy: json["policy"],
      url: json["url"]);

  Map<String, dynamic> toJson() => {
        "ossKey": ossKey,
        "ossAccessKeyId": ossAccessKeyId,
        "signature": signature,
        "host": host,
        "expire": expire,
        "dir": dir,
        "type": type,
        "policy": policy,
        "url": url
      };
}
