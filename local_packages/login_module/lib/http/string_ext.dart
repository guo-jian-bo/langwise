extension StringExt on String? {
  bool isEmptyStr() {
    return this == null || this!.isEmpty == true;
  }
}
