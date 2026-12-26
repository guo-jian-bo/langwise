import 'dart:async';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:flutter/material.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const MyHomePage(title: 'Flutter Demo Home Page'),
    );
  }
}

class MyHomePage extends StatefulWidget {
  const MyHomePage({super.key, required this.title});

  final String title;

  @override
  State<MyHomePage> createState() => _MyHomePageState();
}

class _MyHomePageState extends State<MyHomePage> {
 
 StreamSubscription<AudioErrorEvent>? _errSub;

 StreamSubscription<AudioPlaySuccessEvent>? _successSub;


 AudioPlayerEx audioPlayerEx = AudioPlayerEx(
  businessKey: 'test',
 );

  @override
  void initState() {
    super.initState();
    _errSub = AudioErrorMonitor.instance.addListener(
      'test',
      (event) {
        print("收到错误事件： $event");
      },
    );

    _successSub = AudioErrorMonitor.instance.addSuccessListener(
      'test',
      (event) {
        print("收到成功事件： $event");
      },
    );
    
  }

  @override
  void dispose() {
    _errSub?.cancel();
    _successSub?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
        title: Text(widget.title),
      ),
      body: Center(
        child: Column(
          spacing: 20,
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            
            ElevatedButton(
              onPressed: () async {
                await SinglePlay.playAsset(
                  assetPath: 'success_audio.wav',
                  isMain: false,
                  businessKey: 'test',  
                );
              },
              child: Text('单次资源播放'),
            ),

            ElevatedButton(
              onPressed: () async {
                print(0);
                await SinglePlay.playFileOrNet(
                  url: 'https://track.timelywise.cn/knowledge/letter0918/us/T.mp3?auth_key=1759139607-p9wmnkhy2umv-0-55612d04904dae4d209c92e7f19febd9',
                  businessKey: 'test',
                );
                print(1);
              },
              child: Text('单次网络播放'),
            ),
            ElevatedButton(
              onPressed: () async {
                await audioPlayerEx.playFileOrNetSync(
                  url: 'https://track.timelywise.cn/knowledge/speech/E6ABCF75983BE8DC25468A72CDD016DA.mp3?auth_key=1777213042-ta08xum4klw7-0-7422e0e24b38b8bd70914fcd9ed140c3',
                );
              },
              child: Text('单次网络播放'),
            ),
            ElevatedButton(
              onPressed: () async {
                for(int i = 0; i < 1000; i++){
                  await audioPlayerEx.playFileOrNetSync(
                    url: 'https://track.timelywise.cn/knowledge/speech/E6ABCF75983BE8DC25468A72CDD016DA.mp3?auth_key=1777213042-ta08xum4klw7-0-7422e0e24b38b8bd70914fcd9ed140c3',
                  );
                  print("第$i次播放完成");
                }
              },
              child: Text('循环网络播放'),
            ),

          ],
        ),
      ),
      
    );
  }
}
