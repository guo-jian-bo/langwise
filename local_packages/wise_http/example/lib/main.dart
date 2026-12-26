import 'package:flutter/material.dart';
import 'package:wise_http/wise_http.dart';

void main() {
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  // This widget is the root of your application.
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
  int _counter = 0;

  void _incrementCounter() {
    setState(() {
      _counter++;
    });
  }

  @override
  void initState() {
    super.initState();
    _init();
  }

  void _init() async {
    final wiseHttp = WiseHttp(baseUrl: 'http://api-demo.timelywise.cn:80');
    // 拦截器有顺序要求。认证->缓存->重试->通用
    wiseHttp.addInterceptor(AuthInterceptor(
        config: AuthConfig(
            refreshUrl: 'auth/token/refresh',
            request: RefreshRequest(
                platform: 'PHONE',
                platformId: '8bd2c65345a24c8b9c6c45d16b29f276',
                platformName: 'Sony',
                refreshToken: 'WuBDSdpgBL2VYYWsQ0xc8IMsoX2R8Xkc3Km8diGczYV8gHWG'),
            header: {'APP-ID': '202409180188', 'APP-SIGNATURE': ''},
            onFetchAccessToken: () {
              return 'token';
            },
            onAuthSucceed: (response) {
              // 刷新token成功,缓存个人信息到本地
            },
            onAuthError: (err) {
              // 跳转登录页面
              debugPrint('刷新token失败');
            },
            onFetchHeader: () async {
              return {};
            })));
    wiseHttp.addInterceptor(RetryCurrentInterceptor());
    wiseHttp.addInterceptor(CacheInterceptor(maxStale: const Duration(days: 3)));
    try {
      var response = await wiseHttp
          .request('/auth/sms/send', Method.post, data: {'callingCode': '86', 'phoneNumber': '18272733612'});
      debugPrint('---response:$response');
    } catch (e) {
      debugPrint('---e:$e');
    }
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
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            const Text(
              'You have pushed the button this many times:',
            ),
            Text(
              '$_counter',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: _incrementCounter,
        tooltip: 'Increment',
        child: const Icon(Icons.add),
      ), // This trailing comma makes auto-formatting nicer for build methods.
    );
  }
}
