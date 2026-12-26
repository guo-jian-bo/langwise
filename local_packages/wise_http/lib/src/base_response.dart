class BaseResponse {
  final int? code;
  final String? message;

  const BaseResponse(this.code, this.message);

  Map<String, dynamic> toJson() => {'code': code, 'message': message};

  @override
  String toString() {
    return 'BaseResponse:{code:$code, message:$message}';
  }
}
