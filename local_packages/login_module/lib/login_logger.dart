import 'dart:developer';

import 'package:login_module/logger.dart';

class LoginLogger extends Logger {
  @override
  void d(String msg) {
    log(msg);
  }

  @override
  void e(String msg) {
    log(msg);
  }

  @override
  void i(String msg) {
    log(msg);
  }

  @override
  void w(String msg) {
    log(msg);
  }
}
