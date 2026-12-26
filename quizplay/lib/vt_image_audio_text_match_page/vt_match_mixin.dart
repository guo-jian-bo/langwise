import 'package:common_utils/common_utils.dart';
import 'package:flutter/material.dart';

mixin VtImageMatchPageStateMixin<T extends StatefulWidget> on State<T> {
  TimerUtil? _mPeriodicTimerUtil;

  // 定时器
  void initTimer() {
    // 5分钟/1s回调一次
    _mPeriodicTimerUtil = TimerUtil(mInterval: 200, mTotalTime: 5 * 60 * 1000);
    _mPeriodicTimerUtil?.setOnTimerTickCallback((int tick) {
      // print('---定时器周期秒数, tk:$tk---');
      if (_mPeriodicTimerUtil != null && _mPeriodicTimerUtil!.isActive()) {
        handlePeriodicTimer();
      }
    });
    // 启动倒计时
    _mPeriodicTimerUtil?.startCountDown();
  }

  // 定时器事件
  void handlePeriodicTimer();

  // 销毁计时器
  void invalidTimerUtil() {
    _mPeriodicTimerUtil?.cancel();
    _mPeriodicTimerUtil = null;
  }

  @override
  void dispose() {
    invalidTimerUtil();
    // print('---😆😆销毁定时器😆😆---');
    super.dispose();
  }
}
