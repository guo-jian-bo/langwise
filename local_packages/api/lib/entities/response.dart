/// 统一返回实体
/// 禁止修改
/// 禁止修改
/// 禁止修改
/// 重要的事情说三遍
class ResponseEntity<T> {
  final int code;
  final String? message;
  final T? data;

  ResponseEntity({
    required this.code,
    required this.message,
    this.data,
  });

  factory ResponseEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) => ResponseEntity(
      code: json["code"],
      message: json["message"],
      data: json['data'] == null ? null : (fromJson == null ? json['data'] : fromJson(json['data'])));

  factory ResponseEntity.fromJsonObj(Map<String, dynamic> json, {T? obj}) =>
      ResponseEntity(code: json["code"], message: json["message"], data: obj);

  Map<String, dynamic> toJson() => {"code": code, "message": message, "data": data};
}

/// 统一分页查询
class PageEntity<T> {
  final int page;
  final int pageSize;
  final int total;
  final List<T>? list;

  PageEntity({required this.page, required this.pageSize, required this.total, this.list});

  factory PageEntity.fromJson(Map<String, dynamic> json, {Function? fromJson}) {
    List<T>? list = [];
    if (json["list"] != null && (json["list"] as List).isNotEmpty) {
      if (fromJson != null) {
        list = (json["list"] as List).map((e) => fromJson(e)).cast<T>().toList();
      } else {
        list = json["list"] as List<T>?;
      }
    }

    return PageEntity(page: json["page"], pageSize: json["pageSize"], total: json["total"], list: list);
  }

  Map<String, dynamic> toJson() => {"page": page, "pageSize": pageSize, "total": total, 'list': list};
}

/// 统一列表实体
class ListEntity<T> {
  final List<T>? list;

  ListEntity({this.list});

  factory ListEntity.fromJson(List<dynamic>? json, {Function? fromJson}) {
    List<T>? list = [];
    if (json != null && json.isNotEmpty) {
      if (fromJson != null) {
        list = json.map((e) => fromJson(e)).cast<T>().toList();
      } else {
        list = json as List<T>?;
      }
    }
    return ListEntity(list: list);
  }

  Map<String, dynamic> toJson() => {'list': list};
}
