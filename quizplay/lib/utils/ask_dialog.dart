import 'dart:async';

import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/utils/config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/button_widgets.dart';

class AskDialog {
  /// 展示通用确认弹窗，并透传外部定义的测试 id。
  static Future<bool> showUserAsk({
    required BuildContext context,
    String? title,
    String? content,
    String cancel = "取消",
    bool showCancel = true,
    String define = "确定",
    QuizPlayConfig? config,
    /// 取消按钮的测试 id。
    String? cancelTestId,
    /// 确认按钮的测试 id。
    String? defineTestId,
    void Function()? onCancel,
    void Function()? onDefine,
  }) async {
    bool? ask = await showCupertinoDialog<bool?>(
      context: context,
      builder: (context) {
        return AskUserAskDialogWidget(
          title: title,
          content: content,
          cancel: cancel,
          define: define,
          showCancel: showCancel,
          onCancel: onCancel,
          onDefine: onDefine,
          cancelTestId: cancelTestId,
          defineTestId: defineTestId,
          config: config,
        );
      },
    );
    if (ask == null) return false;
    return ask;
  }

  
}



class AskUserAskDialogWidget extends StatefulWidget {
  /// 弹窗标题。
  final String? title;
  /// 弹窗内容。
  final String? content;
  /// 取消按钮文本。
  final String cancel;
  /// 是否展示取消按钮。
  final bool showCancel;
  /// 确认按钮文本。
  final String define;
  /// 主题配置。
  final QuizPlayConfig? config;
  /// 取消按钮点击回调。
  final void Function()? onCancel;
  /// 确认按钮点击回调。
  final void Function()? onDefine;
  /// 取消按钮测试 id。
  final String? cancelTestId;
  /// 确认按钮测试 id。
  final String? defineTestId;

  const AskUserAskDialogWidget({
    super.key,
    this.title,
    this.content,
    this.cancel = "取消",
    this.showCancel = true,
    this.define = "确定",
    this.config,
    this.onCancel,
    this.onDefine,
    this.cancelTestId,
    this.defineTestId,
  });

  @override
  State<AskUserAskDialogWidget> createState() => _AskUserAskDialogWidgetState();
}

class _AskUserAskDialogWidgetState extends State<AskUserAskDialogWidget> {


  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.black45,
      child: Center(
        child: ClipRRect(
          borderRadius: BorderRadius.circular(16.wMin),
          child: Container(
            width: 640.wMin,
            padding: EdgeInsets.all(40.wMin),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(16.wMin),
              color: widget.config?.quizPlayStyle.cBgSecondary,
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Column(
                  children: [
                    Visibility(
                      visible: widget.title != null,
                      child: Container(
                        alignment: Alignment.center,
                        child: Text(
                          widget.title ?? "",
                          style: TextStyle(
                            fontSize: 28.wMin,
                            fontWeight: FontWeight.w600,
                            color: widget.config?.quizPlayStyle.cTextPrimary,
                          ),
                        ),
                      ),
                    ),
                    SizedBox(height: 16.wMin),
                    Visibility(
                      visible: widget.content != null,
                      child: Container(
                        alignment: Alignment.center,
                        constraints: BoxConstraints(
                          minHeight: 60.wMin,
                        ),
                        child: Text(
                          widget.content ?? "",
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 20.wMin,
                            color: widget.config?.quizPlayStyle.cTextPrimary,
                            fontWeight: FontWeight.w500,
                            height: 1.6,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 28.wMin),
                Row(
                  spacing: 18.wMin, 
                  children: [
                    Expanded(
                      child: ButtonWidget(
                        text: widget.cancel,
                        height: 64.wMin,
                        fontColor: widget.config?.quizPlayStyle.cTextPrimary??Colors.white,
                        fontSize: 24.wMin,
                        color: widget.config?.quizPlayStyle.cBgTertiary??(const Color(0xff38BDF8)),
                        borderRadius: 12.wMin,
                        sclae: 1.03,
                        testId: widget.cancelTestId,
                        testLabel: widget.cancel,
                        onTap: () {
                          Navigator.of(context).pop(false);
                        },
                      ),
                    ),
                    Expanded(
                      child: ButtonWidget(
                        text: widget.define,
                        height: 64.wMin,
                        fontColor: Colors.white,
                        fontSize: 24.wMin,
                        color: const Color(0xff38BDF8),
                        borderRadius: 12.wMin,
                        sclae: 1.03,
                        testId: widget.defineTestId,
                        testLabel: widget.define,
                        onTap:  () {
                          Navigator.of(context).pop(true);
                        },
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
