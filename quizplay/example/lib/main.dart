import 'package:bot_toast/bot_toast.dart';
import 'package:example/utils/desktop_scroll_behavior.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:lib_common/common.dart';
import 'package:themed/themed.dart';
import 'package:ui_essentials/ui_essentials.dart';

import 'new_quiz_page.dart';
import 'platform/platform_init.dart';
import 'quiz_list_page.dart';
import 'theme/dark_theme.dart';
import 'theme/theme_utils.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  ThemeUtils.initTheme();
  await StorageUtil().init();
  
  // 平台相关初始化（Web 端会跳过）
  await initWindowManager();
  await initCacheConfig();

  await SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);

  SystemChrome.setEnabledSystemUIMode(SystemUiMode.manual, overlays: []).then((_) {
    runApp(const MyApp());
  });
  
}


class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return Themed(
      defaultTheme: darkTheme,
      child: MaterialApp(
        title: 'Flutter Demo',
        builder: BotToastInit(),
        scrollBehavior: DesktopScrollBehavior(),
        //2.注册路由观察者
        navigatorObservers: [BotToastNavigatorObserver()],
        theme: ThemeData(
          colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
          useMaterial3: true,
          pageTransitionsTheme: const PageTransitionsTheme(
            builders: {
              TargetPlatform.android: FadeUpwardsPageTransitionsBuilder(),
              TargetPlatform.iOS: FadeUpwardsPageTransitionsBuilder(),
            },
          ),
        ),
        
        home: const MyHomePage(title: 'Flutter Demo Home Page'),
      ),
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

  @override
  void initState() {
    super.initState();
    
  }

  @override
  Widget build(BuildContext context) {
    ScreenUtils(
      designSize: MediaQuery.of(context).orientation == Orientation.landscape
          ? const Size(1920, 1080)
          : const Size(1080, 1920),
    ).initialize(context);

    return Scaffold(
      body: Container(
        width: double.infinity,
        decoration: const BoxDecoration(
          color: Color(0xff121212),
          image: DecorationImage(
            image: AssetImage("images/backgrund_img.png"),
            fit: BoxFit.fill,
          ),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            GestureDetector(
              child: Container(
                width: 500.wMin,
                height: 100.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.wMin),
                  color: Colors.blue,
                ),
                child: Text(
                  "题型列表",
                  style: TextStyle(
                    fontSize: 60.wMin,
                    color: Colors.white,
                  ),
                ),
              ),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) {
                    return const QuizListPage();
                  },
                ));
              },
            ),
            SizedBox(height: 40.wMin),
            GestureDetector(
              child: Container(
                width: 500.wMin,
                height: 100.wMin,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  borderRadius: BorderRadius.circular(20.wMin),
                  color: Colors.deepOrange,
                ),
                child: Text(
                  "新题型",
                  style: TextStyle(
                    fontSize: 60.wMin,
                    color: Colors.white,
                  ),
                ),
              ),
              onTap: () {
                Navigator.push(context, MaterialPageRoute(
                  builder: (context) {
                    return const MewQuizPage();
                  },
                ));
              },
            ),
            SizedBox(height: 40.wMin),
            // GestureDetector(
            //   child: Container(
            //     width: 500.wMin,
            //     height: 100.wMin,
            //     alignment: Alignment.center,
            //     decoration: BoxDecoration(
            //       borderRadius: BorderRadius.circular(20.wMin),
            //       color: Colors.deepOrange,
            //     ),
            //     child: Text(
            //       "音频压测",
            //       style: TextStyle(
            //         fontSize: 60.wMin,
            //         color: Colors.white,
            //       ),
            //     ),
            //   ),
            //   onTap: () {
            //     Navigator.push(context, MaterialPageRoute(
            //       builder: (context) {
            //         return const AlphabetAudioStressPage();
            //       },
            //     ));
            //   },
            // ),
          ],
        ),
      ),
    );
  }
}
