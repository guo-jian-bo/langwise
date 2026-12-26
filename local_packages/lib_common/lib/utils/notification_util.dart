typedef NotificationUtilCallback = void Function(dynamic arg);

class NotificationUtil {
  NotificationUtil._newObject();

  static final NotificationUtil _singleton = NotificationUtil._newObject();

  factory NotificationUtil() => _singleton;

  final _messageQueue = <Object, List<NotificationUtilCallback>>{};

  void register(String eventName, NotificationUtilCallback? callback) {
    if (callback != null) {
      if (_messageQueue[eventName] == null) {
        _messageQueue[eventName] = <NotificationUtilCallback>[];
      }
      _messageQueue[eventName]?.add(callback);
    }
  }

  void unregister(String eventName, NotificationUtilCallback? callback) {
    if (callback != null) {
      var list = _messageQueue[eventName];
      if (list != null) {
        list.remove(callback);
      }
    }
  }

  void notify(String eventName, [Map<String, dynamic>? arg]) {
    var list = _messageQueue[eventName];
    if (list != null && list.isNotEmpty) {
      for (var i = 0; i < list.length; i++) {
        list[i](arg);
      }
    }
  }
}

const loginSuccessEvent = 'LOGIN_SUCCESS_EVENT';
const logoutSuccessEvent = 'LOGOUT_SUCCESS_EVENT';
const imSDKInitSuccessEvent = 'IM_SDK_INIT_SUCCESS_EVENT';
