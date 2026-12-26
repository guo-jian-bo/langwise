import 'package:flutter/material.dart';

import 'package:permissions_macos_plugin/permissions_macos_plugin.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatefulWidget {
  const MyApp({super.key});

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      home: Scaffold(
        appBar: AppBar(
          title: const Text('Plugin example app'),
        ),
        body: Center(
          child: Column(
            children: [
              TextButton(
                child: const Text("获取通知权限"),
                onPressed: () async{
                  PermissionsMacosPluginStatus res = await PermissionsMacosPlugin.requestNotification();
                  print(res);
                },
              ),
              TextButton(
                child: const Text("打开设置"),
                onPressed: () async{
                  await PermissionsMacosPlugin.openSettings();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}
