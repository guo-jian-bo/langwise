class WiseDnsUtils {
  static WiseDnsUtils? _instance;

  static WiseDnsUtils get instance {
    _instance ??= WiseDnsUtils._();
    return _instance!;
  }

  WiseDnsUtils._();
}
