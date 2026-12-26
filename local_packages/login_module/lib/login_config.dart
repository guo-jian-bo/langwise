class LoginConfig {
  bool enableLog = true;
  bool enableToast = false;
  bool enableLoading = false;
}

extension LoginConfigExtension on LoginConfig {
  LoginConfig copyWith(
      {bool? enableLog, bool? enableToast, bool? enableLoading}) {
    return LoginConfig()
      ..enableLog = enableLog ?? this.enableLog
      ..enableLoading = enableLoading ?? this.enableLoading
      ..enableToast = enableToast ?? this.enableToast;
  }
}
