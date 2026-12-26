import 'package:bot_toast/bot_toast.dart';
import 'package:flutter/material.dart';

import 'package:flutter/services.dart';
import 'package:lib_common/components/widget/wise_back_button.dart';
import 'package:lib_common/components/widget/wise_ordinary_button.dart';
import 'package:lib_common/components/widget/wise_switch.dart';
import 'package:lib_common/components/widget/wise_stroke_text.dart';
import 'package:lib_common/utils/wise_dialog_utils.dart';
import 'package:lib_common/utils/wise_toast_utils.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  bool _isSwitch = false;

  @override
  void initState() {
    super.initState();
  }


  @override
  Widget build(BuildContext context) {
    final botToastBuilder = BotToastInit();
    // ScreenUtil.init(context, designSize: Size(720, 1280));
    return MaterialApp(
      builder: (context, child) {
        child = botToastBuilder(context, child);
        return child;
      },
      navigatorObservers: [BotToastNavigatorObserver()],
      home: Scaffold(
          appBar: AppBar(
            title: const Text('Plugin example app'),
          ),
          body: Builder(builder: (context) {
            WiseDialogUtils.instance.init(context, 720, 1280);
            return SizedBox(
              width: MediaQuery.of(context).size.width,
              child: SingleChildScrollView(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.center,
                  mainAxisSize: MainAxisSize.max,
                  children: [
                    WiseSwitch(
                      _isSwitch,
                      (p0) {
                        setState(() {
                          _isSwitch = p0;
                        });
                      },
                      width: 150,
                      height: 50,
                    ),
                    WiseBackButton(
                      width: 44,
                      height: 44,
                      onTap: () {
                        debugPrint("点击了返回按钮");
                      },
                    ),
                    ElevatedButton(
                        onPressed: () {
                          WiseDialogUtils.instance.init(context, 720, 1280);
                          // ScreenUtil.init(context, designSize: Size(720, 1280));
                        },
                        child: const Text("初始化")),
                    ElevatedButton(
                        onPressed: () {
                          debugPrint(
                              "当前屏幕状态-> ${MediaQuery.of(context).orientation}");
                          if (MediaQuery.of(context).orientation ==
                              Orientation.landscape) {
                            SystemChrome.setPreferredOrientations([
                              DeviceOrientation.portraitUp,
                              DeviceOrientation.portraitDown
                            ]);
                          } else {
                            SystemChrome.setPreferredOrientations([
                              DeviceOrientation.landscapeLeft,
                              DeviceOrientation.landscapeRight
                            ]);
                          }
                        },
                        child: const Text("切换横竖屏")),
                    ElevatedButton(
                        onPressed: () {
                          setState(() {});
                          WiseDialogUtils.instance.showStandardDialog(
                            title: "这是标题",
                            content: "这是内容",
                            cancelText: "取消",
                            confirmText: "确认",
                            onCancel: () {
                              debugPrint('取消事件');
                            },
                            onConfirm: () {
                              debugPrint('确认事件');
                            },
                            barrierDismissible: true,
                            context: context,
                          );
                        },
                        child: const Text("显示标准确认弹窗")),
                    ElevatedButton(
                        onPressed: () {
                          setState(() {});
                          WiseDialogUtils.instance.showInputDialog(
                            title: "这是标题",
                            cancelText: "取消",
                            confirmText: "确认",
                            onCancel: () {
                              debugPrint('取消事件');
                            },
                            onConfirm: (text) {
                              debugPrint('确认事件,$text');
                            },
                            barrierDismissible: true,
                            context: context,
                          );
                        },
                        child: const Text("显示带输入框的弹窗")),
                    ElevatedButton(
                        onPressed: () {
                          setState(() {});
                          WiseDialogUtils.instance.showSelectedDialog(
                            title: "这是标题",
                            barrierDismissible: true,
                            datas: ['周一', '周二', '周三', '周四', '周五', '周六', '周日'],
                            defaultSelects: ['周一', '周三', '周五'],
                            isSingleSelect: true,
                            onConfirm: (value) {
                              debugPrint('确认事件,$value');
                            },
                            context: context,
                          );
                        },
                        child: const Text("显示多选弹窗")),
                    ElevatedButton(
                      onPressed: () {
                        WiseToastUtils.showToast('text');
                      },
                      child: const Text("显示toast"),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        WiseToastUtils.showErrorToast(
                            "显示带错误状态的toast显示带错误状态的toast显示带错误状态的toast显示带错误状态的toast");
                      },
                      child: const Text("显示带错误状态的toast"),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        WiseToastUtils.showDefaultLoading();
                      },
                      child: const Text("显示默认loading"),
                    ),
                    ElevatedButton(
                      onPressed: () {
                        WiseToastUtils.showLoading();
                      },
                      child: const Text("显示自定义loading"),
                    ),
                    const WiseOrdinaryButton(
                      "text",
                      width: 50,
                      height: 40,
                    ),
                    WiseStrokeText("Hello，这是描边文本"),
                  ],
                ),
              ),
            );
          })),
    );
  }
}
