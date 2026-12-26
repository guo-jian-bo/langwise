class CodeUnitUtil {
  static List<String> lowercaseLetters() {
    // 小写字母
    List<String> lowercaseLetters = List.generate(26, (index) => String.fromCharCode(97 + index));
    // print(lowercaseLetters); // ['a', 'b', 'c', ..., 'z']
    return lowercaseLetters;
  }

  static List<String> uppercaseLetters() {
    // 小写字母
    List<String> uppercaseLetters = List.generate(26, (index) => String.fromCharCode(65 + index));
    // print(uppercaseLetters); // ['A', 'B', 'C', ..., 'Z']
    return uppercaseLetters;
  }
}
