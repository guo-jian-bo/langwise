import 'package:flutter/material.dart';
import 'package:video_player/video_player.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  VideoPlayer.ensureInitialized();
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Flutter Demo',
      debugShowCheckedModeBanner: false,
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


  FullScreenUtils fullScreenUtils = FullScreenUtils.instance;


  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            TextButton(
              child: Text("to", style: TextStyle(color: Colors.black, fontSize: 50)),
              onPressed: () {
                Navigator.push(context, MaterialPageRoute(builder: (context) => PlayWidget()));
              },
            ),
            PlayerControllerWidget(
              playerConfig: PlayerControllerConfig(
                isPlaying: true,
                position: Duration(seconds: 5),
                duration: Duration(seconds: 10),
                isABRepeat: true,
                abRepeatStartPosition: Duration(seconds: 0),
                abRepeatEndPosition: Duration(seconds: 5),
              ),
              downloadConfig: PlayerControllerDownloadConfig(
                isShowDownload: true,
                onTap: () {
                  print("下载");
                },
              ),
              favoriteConfig: PlayerControllerFavoriteConfig(
                isShowFavorite: true,
                isFavorite: true,
                onFavorite: (favorite) {
                  
                },
              ),
              volumeConfig: PlayerControllerVolumeConfig(
                isShowVolume: true,
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class PlayWidget extends StatefulWidget {
  const PlayWidget({super.key});

  @override
  State<PlayWidget> createState() => _PlayWidgetState();
}

class _PlayWidgetState extends State<PlayWidget> {
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Container(
          // height: 500,
          // width: 300,
          child: VideoPlayerWidget(
            playList: [
              MediaModel(
                resource: "https://video.timelywise.cn/helper/0925/0925.m3u8?auth_key=1773127772-ee97t141jcr1-0-3d1593a558e72ae9a0534ad5b2c1c3df",
                title: "视频1",
              ),
              // MediaModel(
              //   resource: "http://vjs.zencdn.net/v/oceans.mp4",
              //   title: "视频2",
              // ),
            ],
            onVideoPlayInfoChange: (into) {
              
            },
          ),
        ),
      ),
    );
  }
}
