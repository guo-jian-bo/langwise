import 'dart:math';

extension ListExtension on List {
  // 获取数组中间元素
  List<T> getMiddleElements<T>() {
    if (isEmpty) return [];
    int length = this.length;
    if (length % 2 == 1) {
      // 奇数长度，返回中间一个元素
      return [this[length ~/ 2]];
    } else {
      // 偶数长度，返回中间两个元素
      return [this[(length ~/ 2) - 1], this[length ~/ 2]];
    }
  }

  // 随机取出指定个数的list
  List<T> getRandomElements<T>(int count) {
    Random random = Random();
    List<T> copy = List.of(this as Iterable<T>); // 复制一份，避免修改原列表
    List<T> result = [];

    for (int i = 0; i < count; i++) {
      if (copy.isEmpty) break; // 防止溢出
      int randomIndex = random.nextInt(copy.length);
      result.add(copy[randomIndex]);
      copy.removeAt(randomIndex); // 防止重复
    }

    return result;
  }
}
