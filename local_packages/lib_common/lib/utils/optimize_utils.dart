import 'dart:async';

class OptimizeUtils {
  static throttle(Function func, int milliseconds) {
    Timer? timer;
    return (val) {
      if (timer == null) {
        timer = Timer(Duration(milliseconds: milliseconds), () {
          timer?.cancel();
          timer = null;
        });
        func(val);
      }
    };
  }

  static noneThrottle(Function func, int milliseconds) {
    Timer? timer;
    return () {
      if (timer == null) {
        timer = Timer(Duration(milliseconds: milliseconds), () {
          timer?.cancel();
          timer = null;
        });
        func();
      }
    };
  }

  static multiThrottle(Function func, int milliseconds) {
    Timer? timer;
    return (val1, val2) {
      if (timer == null) {
        timer = Timer(Duration(milliseconds: milliseconds), () {
          timer?.cancel();
          timer = null;
        });
        func(val1, val2);
      }
    };
  }

  static debounce(
    Function func, [
    Duration delay = const Duration(milliseconds: 100),
  ]) {
    Timer? timer;
    return (val) {
      if (timer != null) {
        timer?.cancel();
      }

      timer = Timer(delay, () {
        func(val);
      });
    };
  }
}
