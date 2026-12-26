
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:switch_keyboard_plugin/keyboard_language.dart';

import 'package:switch_keyboard_plugin/switch_keyboard_plugin.dart';
void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  FocusNode focusNode = FocusNode();

  @override
  void initState() {
    super.initState();
  }

  @override
  void dispose() {
    focusNode.dispose();
    super.dispose();
  }


  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Plugin example app'),
        ),
        body: Builder(
          builder: (context) {
            return Center(
              child: Column(
                children: [
                  ElevatedButton(
                    onPressed: () async {
                      final ok = await SwitchKeyboardPlugin.switchKeyboard(KeyboardLanguage.english);
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            ok
                              ? 'Requested English keyboard'
                              : 'Failed to switch keyboard',
                          ),
                        ),
                      );
                    },
                    child: const Text('Switch to English'),
                  ),
                  TextField(
                    focusNode: focusNode,
                    keyboardType: Platform.isIOS ? TextInputType.visiblePassword : TextInputType.text,
                    autocorrect: false,
                    enableSuggestions: false,
                    textCapitalization: TextCapitalization.none,
                    smartDashesType: SmartDashesType.disabled,
                    smartQuotesType: SmartQuotesType.disabled,
                    decoration: const InputDecoration(
                      hintText: 'Enter ASCII text',
                    ),
                    onTapOutside: (event) {
                      focusNode.requestFocus();
                    },
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }
}
