import 'dart:convert';

class LogDataUtils{
  static String toSingleLineJsonSafe(Object input) {
    try {
      if (input is String) {
        final s = input.trim();
        // 尝试解析为 JSON（对象/数组/字符串等）
        final decoded = jsonDecode(s);
        // 压平成紧凑单行 JSON（字符串中的换行会被转义为 \n）
        return jsonEncode(decoded);
      }
      // 非字符串（如 Map/List），直接压平成单行 JSON
      return jsonEncode(input);
    } catch (_) {
      // 非 JSON，按文本处理：去除换行/制表符并折叠空白
      final s = input.toString();
      final withoutBreaks = s.replaceAll(RegExp(r'(\r\n|\r|\n|\t)+'), ' ');
      return withoutBreaks.replaceAll(RegExp(r'\s{2,}'), ' ').trim();
    }
  }
}