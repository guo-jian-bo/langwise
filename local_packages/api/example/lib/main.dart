import 'package:api/api.dart';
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
  int _counter = 0;

  void _incrementCounter() {
    _refreshToken();
    // _removeDevice();
    // _smsLogin();
    // _logout();
  }

  @override
  void initState() {
    super.initState();
    // _init();
    _exercise();
  }

  void _exercise() async {
    try {
      final res = await KnowledgeImpl()
          .list(path: '/knowledge/exercise/test/list', config: RequestConfig(requireToken: true));
      debugPrint('---😆😆成功啦:${res.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
    }
  }

  void _init() async {
    try {
      final res = await AuthImpl().sendSmsCode(
          path: '/auth/sms/send',
          config: RequestConfig(
              data: AuthSmsSendRequestEntity(callingCode: '86', phoneNumber: '18272733612').toJson()));
      debugPrint('---😆😆成功啦:${res.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
    }
  }

  // "deviceType": "PHONE", //必填，可取值PHONE、PAD、OTHER
  // "modelName": "iPhone 12", //必填
  void _smsLogin() async {
    try {
      final res = await AuthImpl().smsLogin(
          path: '/auth/sms/login',
          config: RequestConfig(
              data: AuthSmsLoginRequestEntity(
                      code: '071311',
                      callingCode: '86',
                      phoneNumber: '18272733612',
                      platform: 'PHONE',
                      platformName: 'iPhone 12',
                      platformId: 'e200738ffc7047c9b219b4b66aad916c')
                  .toJson()));
      debugPrint('---😆😆成功啦:${res.data?.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
    }
  }

  void _removeDevice() async {
    try {
      final res = await AuthImpl().removeDevice(
          path: '/auth/sms/login/continue',
          config: RequestConfig(
              data: AuthSmsRemoveDeviceRequestEntity(
                      platform: 'PHONE',
                      platformName: 'iPhone 12',
                      platformId: 'e200738ffc7047c9b219b4b66aad916c',
                      requestId: '')
                  .toJson()));
      debugPrint('---😆😆成功啦:${res.data?.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
    }
  }

  void _refreshToken() async {
    try {
      final res = await AuthImpl().refreshToken(
          path: '/auth/token/refresh',
          config: RequestConfig(
              data: AuthRefreshTokenRequestEntity(
                      platform: 'PHONE',
                      platformName: 'iPhone 12',
                      platformId: 'e200738ffc7047c9b219b4b66aad916c',
                      refreshToken: 'IxATU1tOPocvBSNxrKlpqE3lfUaySa0Uw0vSKVIXVYnWZrkX')
                  .toJson()));
      debugPrint('---😆😆成功啦:${res.data?.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
    }
  }

  void _logout() async {
    try {
      final res = await AuthImpl().logout(
          path: '/auth/logout',
          config: RequestConfig(
              data: AuthLogoutRequestEntity(
                      platform: 'PHONE',
                      platformName: 'iPhone 12',
                      platformId: 'e200738ffc7047c9b219b4b66aad916c',
                      refreshToken: 'IxATU1tOPocvBSNxrKlpqE3lfUaySa0Uw0vSKVIXVYnWZrkX')
                  .toJson()));
      debugPrint('---😆😆成功啦:${res.toJson()}😆😆---');
    } catch (e) {
      debugPrint('---😆😆异常了e:$e😆😆---');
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
