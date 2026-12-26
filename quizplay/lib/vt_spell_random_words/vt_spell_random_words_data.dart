import 'package:flutter/material.dart';

class VtSpellRandomWordsData {
  final int id;
  final GlobalKey? key;
  final int? index;
  final String? title;

  // 是否显示
  bool isShow;

  // 是否正确
  bool isSucceed;

  // 输入/选择模式
  bool isTyping;

  final TextEditingController textEditingController = TextEditingController();

  final FocusNode focusNode = FocusNode();

  VtSpellRandomWordsData({
    required this.id,
    this.key,
    this.index,
    this.title,
    this.isShow = false,
    this.isSucceed = true,
    this.isTyping = false,
  });

  VtSpellRandomWordsData copyWith({
    int? id,
    GlobalKey? key,
    int? index,
    String? title,
    String? image,
    bool? isShow,
    bool? isSucceed,
    bool? isTyping,
  }) {
    return VtSpellRandomWordsData(
        id: id ?? this.id,
        key: key ?? this.key,
        index: index ?? this.index,
        title: title ?? this.title,
        isShow: isShow ?? this.isShow,
        isSucceed: isSucceed ?? this.isSucceed,
        isTyping: isTyping ?? this.isTyping);
  }

  @override
  int get hashCode => Object.hash(index, title);

  @override
  bool operator ==(Object other) =>
      other.runtimeType == runtimeType &&
      other is VtSpellRandomWordsData &&
      other.index == index &&
      other.title == title;

  @override
  String toString() {
    return '{id: $id, key:$key, index:$index, title:$title,isShow:$isShow}';
  }
}
