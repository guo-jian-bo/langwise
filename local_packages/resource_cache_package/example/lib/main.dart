import 'dart:io';

import 'package:flutter/material.dart';
import 'package:path_provider/path_provider.dart';
import 'package:resource_cache_package/resource_cache_package.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  
  // 初始化缓存管理器
  final dir = await getApplicationCacheDirectory();
  // await ResourceCacheManager.instance.init(
  //   ResourceCacheConfig(
  //     basePath: '${dir.path}/resource_cache',
  //     imageMaxSizeMB: 100,
  //     audioMaxSizeMB: 200,
  //     videoMaxSizeMB: 500,
  //     otherMaxSizeMB: 100,
  //     imageExpireSeconds: 7 * 24 * 3600,
  //     retryDelays: [200, 500, 1000],
  //     enableLog: true,
  //   ),
  // );

  ResourceCacheManager.instance.init(
    basePath: '${dir.path}/resource_cache',
  );
  
  runApp(const MyApp());
}

class MyApp extends StatelessWidget {
  const MyApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Resource Cache Demo',
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: Colors.deepPurple),
        useMaterial3: true,
      ),
      home: const CacheTestPage(),
    );
  }
}

/// 测试图片 URL 列表
const testImageUrls = [
  // 课程封面
"https://img.timelywise.cn/u/861273427f8ece51dff5ba64ac6fe6ce/28_1f04a65f-951d-6f10-b718-07a9eb06953d.png?auth_key=1779024827-z02q6jhx5c9n-0-c7ae8d64bab974aa28b77ed7aa2a49b7", // courseCoverUrl - LangWise官方课程封面

// 模块封面
"https://img.timelywise.cn/knowledge/semantic/3BB26155A3C95B334073BC26FF9830EA.webp?auth_key=1779024827-tqy2crqfy4p4-0-215da150256fbe7370d0e41d63317d87", // moduleCoverUrl - 社区生活 (moduleId=599)
"https://img.timelywise.cn/knowledge/semantic/208D7D118C8949009E5A16AB8CBC8A28.webp?auth_key=1779024827-kp36gaubvllq-0-fb480e431b5742a82b3837d61f74c709", // modules[0].coverUrl - 学校生活 (moduleId=598)

// 单元目标封面 (所有unit共用)
"https://img.timelywise.cn/knowledge/cover/qJ68E58bsoqmNvyVMwwjMifMSqoRluvvganIYI3J99g7pgeS.webp?auth_key=1779024827-y4hynbbkfcxr-0-621228b200c976adb8342be6eb8b8249", // Unit 1 - 单元目标
"https://img.timelywise.cn/knowledge/cover/qJ68E58bsoqmNvyVMwwjMifMSqoRluvvganIYI3J99g7pgeS.webp?auth_key=1779024827-h3jc2nhbd6he-0-600f97b28f71c192a47d580472098b09", // Unit 2 - 单元目标
"https://img.timelywise.cn/knowledge/cover/qJ68E58bsoqmNvyVMwwjMifMSqoRluvvganIYI3J99g7pgeS.webp?auth_key=1779024827-f01v02qfq7tj-0-985c44c12251599eec061e3f2fca0dfc", // Unit 3 - 单元目标
"https://img.timelywise.cn/knowledge/cover/qJ68E58bsoqmNvyVMwwjMifMSqoRluvvganIYI3J99g7pgeS.webp?auth_key=1779024827-b5tlqbb28kfs-0-a9f4bf0477d50ee72317b2497f7ee50d", // Unit 4 - 单元目标

// Unit 1 (社区环境) 课程封面
"https://img.timelywise.cn/knowledge/semantic/7ECCBA4D4CD661D48AFF5428B9AE9C87.webp?auth_key=1779024827-w6m8xszun6pg-0-48714a70bb42e14b7faa6ccb539ae555", // Unit 1 - 先导课(入门级)
"https://img.timelywise.cn/knowledge/semantic/40415A5CC608D0727801DE5FAD108BBD.webp?auth_key=1779024827-d5l9xqqlqprt-0-589694097875241efc9a6695df2191ea", // Unit 1 - 词汇发音(入门级)
"https://img.timelywise.cn/knowledge/semantic/6CF1BFD4121BC0E337EB05ABB4B3E0B8.webp?auth_key=1779024827-czvskv205zzt-0-f5c731363ec2887b41e38810aa16529f", // Unit 1 - 词汇综合(入门级)
"https://img.timelywise.cn/knowledge/semantic/5A0DC8E3F0CD8C23A6D10824F26BF501.webp?auth_key=1779024827-usf41mlumfqd-0-9b4ac31927fc9f5697a95d00804cc7b9", // Unit 1 - 语法(入门级)
"https://img.timelywise.cn/knowledge/semantic/380A616DC836F23770CB24FFFD146FBA.webp?auth_key=1779024827-y2t70qeemhlc-0-7ea8fe70b6d78b849455d1abffc6972a", // Unit 1 - 阅读(入门级)
"https://img.timelywise.cn/knowledge/semantic/0B0D767C57F2000069C5A9405A729933.webp?auth_key=1779024827-lyct6ycws6tb-0-0466be38e85dcfbd920dd6902c691dbf", // Unit 1 - 听力(入门级)
"https://img.timelywise.cn/knowledge/semantic/2F40C6DA2A38512EC56ADF908E5686D2.webp?auth_key=1779024827-gypawzhtgwyw-0-37014b135467393d4daff58768b0b0fd", // Unit 1 - 口语(入门级)

// Unit 2 (位置信息) 课程封面
"https://img.timelywise.cn/knowledge/semantic/1402B6F88183244CB73BAACC6694BDDB.webp?auth_key=1779024827-rzbeq4u1ry7z-0-7fe9db9d7174d8f9f31ab32b14085e22", // Unit 2 - 先导课(入门级)
"https://img.timelywise.cn/knowledge/semantic/F072D96F7CF0119663ED27A121EA4B76.webp?auth_key=1779024827-wrjuw773an2g-0-d574a9bf2a522abc2f03e2d75de55188", // Unit 2 - 词汇发音(入门级)
"https://img.timelywise.cn/knowledge/semantic/BE05D15B72CC86D6F5F1B069BDFF67CB.webp?auth_key=1779024827-tku2pcfwmg7u-0-c540807dfaab4b945afc574dfdb20fda", // Unit 2 - 词汇综合(入门级)
"https://img.timelywise.cn/knowledge/semantic/709E8A34F5415186E31B594875AE62BF.webp?auth_key=1779024827-cwe9us5bgjlq-0-c6ffe40117a51f09991bf2a9143612d9", // Unit 2 - 语法(入门级)
"https://img.timelywise.cn/knowledge/semantic/C04A51AF096688EA2C8B470449BBE916.webp?auth_key=1779024827-4j52fd379k90-0-623694c97b2ea8c4982bf3821b052302", // Unit 2 - 阅读(入门级)
"https://img.timelywise.cn/knowledge/semantic/12593D57F114FB12DD13D97F8D6D8C2D.webp?auth_key=1779024827-pc3473kch7py-0-b95217af1d08086dc81fccb72dc8de01", // Unit 2 - 听力(入门级)
"https://img.timelywise.cn/knowledge/semantic/CCC4C7D4D8EEBAA09854D344633BFD0C.webp?auth_key=1779024827-gry61tv58zms-0-a9c030a5b599d908123882c5b1089b02", // Unit 2 - 口语(入门级)

// Unit 3 (社区活动) 课程封面
"https://img.timelywise.cn/knowledge/semantic/8E85720F381D257F9430B1877A03E454.webp?auth_key=1779024827-49wdbcmh2159-0-b4e4e817c2c86277cebeaddae716b463", // Unit 3 - 先导课(入门级)
"https://img.timelywise.cn/knowledge/semantic/AE212CDA551ECFE5FC16289C28F50E57.webp?auth_key=1779024827-95upen01ed4l-0-f97b7a3a21266a9da8058a9bf58acbcf", // Unit 3 - 词汇发音(入门级)
"https://img.timelywise.cn/knowledge/semantic/BDBC795B1186C5EFEB339DB2BCF276F0.webp?auth_key=1779024827-j678av1yn8sl-0-1c5abe1a49db242e229c928f5fc3f885", // Unit 3 - 词汇综合(入门级)
"https://img.timelywise.cn/knowledge/semantic/151BFB607A0C6E9A7233306EC0A03AB7.webp?auth_key=1779024827-mcgh7na4txah-0-560015c6a4d372174ee2a5d5b67cd5d5", // Unit 3 - 语法(入门级)
"https://img.timelywise.cn/knowledge/semantic/D989A3442B85FCEE7C9912ACD3A7CF97.webp?auth_key=1779024827-jksagqqs8sye-0-4c73de2d4294adc61539328345d5d424", // Unit 3 - 阅读(入门级)
"https://img.timelywise.cn/knowledge/semantic/9382041155557B426FF019963F765CAC.webp?auth_key=1779024827-d1dwvcqmrc7t-0-8599855ebe34c7c6aa3482d6900474a0", // Unit 3 - 听力(入门级)
"https://img.timelywise.cn/knowledge/semantic/4206791C61980BE5EABA60A8DB6BEDE9.webp?auth_key=1779024827-hp9m3r3sd05t-0-993674f97a223606c2687228275254b4", // Unit 3 - 口语(入门级)

// Unit 4 (工作地点) 课程封面
"https://img.timelywise.cn/knowledge/semantic/02912A4A674816A7B14D2290BC7B0C9D.webp?auth_key=1779024827-m8xllwysw7bk-0-bf4ab6d88dcc3a87f8899268716c0fd8", // Unit 4 - 先导课(入门级)
"https://img.timelywise.cn/knowledge/semantic/207ED90141062FF2F6D0F9EE91467A7C.webp?auth_key=1779024827-s7v0shj2r03x-0-ccf69d80eecf1fcdfde18546ee8deeb0", // Unit 4 - 词汇发音(入门级)
"https://img.timelywise.cn/knowledge/semantic/29F6FEE398AEC7791D514A3BB9B4BACA.webp?auth_key=1779024827-0jthb82h90mk-0-b9c651d483c04f4e5f41c6e931c5c26c", // Unit 4 - 词汇综合(入门级)
"https://img.timelywise.cn/knowledge/semantic/B3CA3A9EB45C43CD1FBF2820883D9353.webp?auth_key=1779024827-lnyl79fglk3q-0-7c68401c763121b031ee0bab5c7c628c", // Unit 4 - 语法(入门级)
"https://img.timelywise.cn/knowledge/semantic/24F17FA1E5B930C968424C8B2F68BEB1.webp?auth_key=1779024827-mxrhqyx9fe36-0-b89e8d3fc952c3af733a96d240676800", // Unit 4 - 阅读(入门级) / 听力(入门级)
"https://img.timelywise.cn/knowledge/semantic/2F3518BB837801A39424655652579CF1.webp?auth_key=1779024827-gn2a0nqu46ud-0-d8fabeffd110815920c2d64d6ecc4bf0", // Unit 4 - 口语(入门级)
// 模块封面
"https://img.timelywise.cn/course/19BCA57133C98488FF574A18D8385254.webp?auth_key=1779025232-2t9g50nwk2td-0-3f5840355e3fb834a57fe890ce85cad0", // moduleCoverUrl - 社区生活 (moduleId=599)

// 国家/地区图标
"https://openpic.timelywise.cn/icon/style/locale/us.webp", // 美音图标 (多处使用)
"https://openpic.timelywise.cn/icon/style/locale/uk.webp", // 英音图标 (多处使用)

// 知识内容图片 (按知识点顺序)

// school 单词相关
"https://img.timelywise.cn/knowledge/semantic/F072D96F7CF0119663ED27A121EA4B76.webp?auth_key=1779025232-f56e0xkhpxrp-0-cd65ebd0f93b2477dbee0d8c34d0cf5f", // school 单词图片 / firstFrameUrl

// home 单词相关
"https://img.timelywise.cn/knowledge/semantic/BE05D15B72CC86D6F5F1B069BDFF67CB.webp?auth_key=1779025232-d7w99kxer902-0-0e4398a1208bcbe85cee27b1e305b4e6", // home 单词图片 / firstFrameUrl

// hospital 单词相关
"https://img.timelywise.cn/knowledge/semantic/32D6214287D97FA1865ADE96C7C0FE46.webp?auth_key=1779025232-t88vd3l18z64-0-d5e15534ea3024f022e2fa36dc8bf8aa", // hospital 单词图片 / firstFrameUrl

// pharmacy 单词相关
"https://img.timelywise.cn/knowledge/semantic/12593D57F114FB12DD13D97F8D6D8C2D.webp?auth_key=1779025232-lgfstuda2q2h-0-02d53e2e093b007cf4dbc67a40118f43", // pharmacy 单词图片 / firstFrameUrl

// hotel 单词相关
"https://img.timelywise.cn/knowledge/semantic/F3D92CC0BEE215CF6AEC3371458AD367.webp?auth_key=1779025232-ujbm6132ju4j-0-9c0f08d6c5e6ff8ac62ff99bd89e1361", // hotel 单词图片 / firstFrameUrl

// cinema 单词相关
"https://img.timelywise.cn/knowledge/semantic/1402B6F88183244CB73BAACC6694BDDB.webp?auth_key=1779025232-kxvr60rc7vfl-0-c56f2ac60022cb818893a94844df0e27", // cinema 单词图片 / firstFrameUrl

// bank 单词相关
"https://img.timelywise.cn/knowledge/semantic/F4B34411CE2619642AA9D0EBDEA1984A.webp?auth_key=1779025232-0jrxj0edmraq-0-e43e2f0e646049e67375e0e5ce5984a7", // bank 单词图片 / firstFrameUrl

// park 单词相关
"https://img.timelywise.cn/knowledge/semantic/9E4F85E8481C963181489CD302BAF84C.webp?auth_key=1779025232-y5vw60bfgn1s-0-b4ad86a4bf859400b2828ac9b609d0b0", // park 单词图片 / firstFrameUrl

// police station 短语相关
"https://img.timelywise.cn/knowledge/semantic/0CF535CC5A23626C3ACD78E85DD17ECE.webp?auth_key=1779025232-phaaf1wu4fc0-0-24371dc6dc37af50a5b40bbff75b6eac", // police station 图片 / firstFrameUrl

// post office 短语相关
"https://img.timelywise.cn/knowledge/semantic/B5131F859FABAF95B3C2A2ABE2B02350.webp?auth_key=1779025232-yn6vujqn4bxp-0-a47894f3111dc6d41a26d7646e3900f1", // post office 图片 / firstFrameUrl

// shopping mall 短语相关
"https://img.timelywise.cn/knowledge/semantic/6C56F8EFA9AB624A0672EBB00CB17FD9.webp?auth_key=1779025232-7m70k48r4tmh-0-2984e16a9c0cee540efb5ce1131fc1c0", // shopping mall 图片 / firstFrameUrl

// bookstore 单词相关
"https://img.timelywise.cn/knowledge/semantic/36B53B197CE09E48B11B370E0E7E8845.webp?auth_key=1779025232-9h9g0rt6p5k1-0-3315d9449b5777474884ba05f6774136", // bookstore 图片 / firstFrameUrl

// office building 短语相关
"https://img.timelywise.cn/knowledge/semantic/05458A9C6D68B9DD1FC7FC3E04D968AB.webp?auth_key=1779025232-e850sxmwnj1h-0-01328d8f3d4920be72ceda90d48a6753", // office building 图片 / firstFrameUrl

// bus station 短语相关
"https://img.timelywise.cn/knowledge/semantic/C04A51AF096688EA2C8B470449BBE916.webp?auth_key=1779025232-wv2kcpax53zq-0-9e7f43e6a7eeef189321651760670806", // bus station 图片 / firstFrameUrl

// behind 介词相关
"https://img.timelywise.cn/knowledge/semantic/24214AB44A48F5DAFB73C6CF9217C372.webp?auth_key=1779025232-xrbcqcjv5bhb-0-19427891ffa7dbb7f49c96554e2f4846", // behind 单词图片 / firstFrameUrl

// in front of 短语相关
"https://img.timelywise.cn/knowledge/semantic/D82598E2D151A484CF129C6C475BAFA6.webp?auth_key=1779025232-kk04jhzmusq0-0-28d7c985cf734efdebd5e714dc452905", // in front of 图片 / firstFrameUrl

// in 介词相关
"https://img.timelywise.cn/knowledge/semantic/187F3540EF8460595AFD3645EC8925E0.webp?auth_key=1779025232-xbu3gckgt57h-0-cc0d09cfe9ec65948d63c2c07b9ea2bb", // in 单词图片 / firstFrameUrl

// at 介词相关
"https://img.timelywise.cn/knowledge/semantic/7A0A6F9DDD4AD5777C25F990CF12B325.webp?auth_key=1779025232-llew4zxj1a64-0-1e924d6b14b47e40e8326de5d178768b", // at 单词图片 / firstFrameUrl

// beside 介词相关
"https://img.timelywise.cn/knowledge/semantic/9781FAE57EA64F515BB19C71854FC0AC.webp?auth_key=1779025232-863t30vun251-0-d24b5dd7c74326d2ab91c96ee5935a3e", // beside 单词图片 / firstFrameUrl

// opposite 介词相关
"https://img.timelywise.cn/knowledge/semantic/016E4205AE08A1AE39C63B3F9CF6BFD4.webp?auth_key=1779025232-12rafsv2ew8x-0-0108a5e9946dbcc8158e11763de2b7d9", // opposite 单词图片 / firstFrameUrl

// I am going to school. 句子相关
"https://img.timelywise.cn/knowledge/semantic/CCC4C7D4D8EEBAA09854D344633BFD0C.webp?auth_key=1779025233-sgz2vm5y3h61-0-a67df504f6a8bb218d9635327285dbe2", // I am going to school 图片 / firstFrameUrl

// I am going home. 句子相关
"https://img.timelywise.cn/knowledge/semantic/0B53F3FB868DBD15260DE8D22ED5A071.webp?auth_key=1779025233-ch9fu6nn5muh-0-a226637221dd44612302a97b98b87f0d", // I am going home 图片 / firstFrameUrl

// I am going to the hospital. 句子相关
"https://img.timelywise.cn/knowledge/semantic/375E076ED34418CDE6246C3703FD2E2F.webp?auth_key=1779025233-wt7fen0xfy0d-0-12bc2940d0f0e7586d37a943813e901e", // I am going to the hospital 图片 / firstFrameUrl

// I am going to the pharmacy. 句子相关
"https://img.timelywise.cn/knowledge/semantic/8741DBA3382141A6E32AB8CBA69654DC.webp?auth_key=1779025233-5pg19qm6hmkr-0-da28a018cdc833d7227d96e99cd520c2", // I am going to the pharmacy 图片 / firstFrameUrl

// I am going to the hotel. 句子相关
"https://img.timelywise.cn/knowledge/semantic/05389918450974E3D272643C8BED7B05.webp?auth_key=1779025233-dxn283hmgztz-0-45d7a7b019a802882c7000e5b7b3bb9b", // I am going to the hotel 图片 / firstFrameUrl

// I am going to the cinema. 句子相关
"https://img.timelywise.cn/knowledge/semantic/19D0FF9EE481E9FA5532CCCA6043BBC1.webp?auth_key=1779025233-h0ddm4b45j6c-0-db5d8e2696988e10589b064117c73d54", // I am going to the cinema 图片 / firstFrameUrl

// I am going to the bank. 句子相关
"https://img.timelywise.cn/knowledge/semantic/EF3062B6289DB181FF8A86EC34F60707.webp?auth_key=1779025233-ggurf9vsb3nu-0-ebc9aec66403d5c00859994ba19b7815", // I am going to the bank 图片 / firstFrameUrl

// I am going to the park. 句子相关
"https://img.timelywise.cn/knowledge/semantic/151BFB607A0C6E9A7233306EC0A03AB7.webp?auth_key=1779025233-6tk19aktq172-0-74087fae8f605c1edb56bf0f3f81f492", // I am going to the park 图片 / firstFrameUrl

// I am going to the police station. 句子相关
"https://img.timelywise.cn/knowledge/semantic/709E8A34F5415186E31B594875AE62BF.webp?auth_key=1779025233-0fle8avjypxp-0-02d0a8e58136260468bb9920be3771e3", // I am going to the police station 图片 / firstFrameUrl

// I am going to the post office. 句子相关
"https://img.timelywise.cn/knowledge/semantic/C137340CA78FE16038F180154CB71F2A.webp?auth_key=1779025233-djl59qgeqm6u-0-380547ec7b3010be25f4965b9057148f", // I am going to the post office 图片 / firstFrameUrl

// I am going to the shopping mall. 句子相关
"https://img.timelywise.cn/knowledge/semantic/3D58C971464782210927DB5401A13CD3.webp?auth_key=1779025233-l8lfy31wfhnl-0-1e50a7c608e60497eea10eb53e325f9d", // I am going to the shopping mall 图片 / firstFrameUrl

// I am going to the bookstore. 句子相关
"https://img.timelywise.cn/knowledge/semantic/1070CDEA7BA21B763593E3FF01C036B6.webp?auth_key=1779025233-bzv9saezu6ba-0-ea6a80818a644af884db499282e0cab0", // I am going to the bookstore 图片 / firstFrameUrl

// I am going to the office building. 句子相关
"https://img.timelywise.cn/knowledge/semantic/1C461F3143628CB5970DB97718EC88C7.webp?auth_key=1779025233-kvk3rurwtlqu-0-bd438e036cbd54344ea45d0f1cba9a75", // I am going to the office building 图片 / firstFrameUrl

// I am going to the bus station. 句子相关
"https://img.timelywise.cn/knowledge/semantic/8D595E207B24234D59EDA7A3ADD960B8.webp?auth_key=1779025233-8xyeskp67gkr-0-cc8b872423f409c9733ae1fd80935df5", // I am going to the bus station 图片 / firstFrameUrl

// Where are you going? 句子相关
"https://img.timelywise.cn/knowledge/semantic/2257F4004EC730EA1960BC6DF09FBB78.webp?auth_key=1779025233-0a5xr31e40nk-0-3fbbd55820e3898c0acb3b5dc3e25557", // Where are you going? 图片 / firstFrameUrl

// I am behind the police station. 句子相关
"https://img.timelywise.cn/knowledge/semantic/1883A72CD1226A4998A11C80E5FF230E.webp?auth_key=1779025233-gv5rnwxyfm48-0-584579417688323e532b2fb342ffb933", // I am behind the police station 图片 / firstFrameUrl

// I am behind the post office. 句子相关
"https://img.timelywise.cn/knowledge/semantic/8A76C3BC5584A71D7E379FB10DA66E51.webp?auth_key=1779025233-t0rvt004lpw2-0-2c816e4887fbc11ce44b2a0fb6076484", // I am behind the post office 图片 / firstFrameUrl

// I am in front of the office building. 句子相关
"https://img.timelywise.cn/knowledge/semantic/ED12204BB318D1FAE810FC4E6268F09E.webp?auth_key=1779025233-aaxyu2p0cvs1-0-d2b1308477fa4a77767702b3517cd7a6", // I am in front of the office building 图片 / firstFrameUrl

// I am in front of the shopping mall. 句子相关
"https://img.timelywise.cn/knowledge/semantic/3020459D655CFCE6E4B8BA870D2D753E.webp?auth_key=1779025233-2ah37rga91ye-0-0853ffe84ccdaa7959b94b4448d39917", // I am in front of the shopping mall 图片 / firstFrameUrl

// I am in the bookstore. 句子相关
"https://img.timelywise.cn/knowledge/semantic/9A87F588C3A9FE288A387E89EEFE383B.webp?auth_key=1779025233-d1fmz1kgrjfp-0-3d5bda4eb6e2acd95387aa79edcf5ff4", // I am in the bookstore 图片 / firstFrameUrl

// I am at home. 句子相关
"https://img.timelywise.cn/knowledge/semantic/C53198112B604FC764531154435799C3.webp?auth_key=1779025233-1knwanhc8adn-0-e5f813c632c39e5c1690e39d0f4abbdd", // I am at home 图片 / firstFrameUrl

// Where are you? 句子相关
"https://img.timelywise.cn/knowledge/semantic/C5C993F81F4797B6DB33DADF8F972645.webp?auth_key=1779025233-ncl5udttmfrs-0-9a1761a2db4cf5f421ed1ec5e5853ec3", // Where are you? 图片 / firstFrameUrl

// The hotel is beside the cinema. 句子相关
"https://img.timelywise.cn/knowledge/semantic/CCC8180193BC26C8C806D8520562EFDA.webp?auth_key=1779025233-eluwjh9ttzm9-0-625701fc6185d675a6679cb539453946", // The hotel is beside the cinema 图片 / firstFrameUrl

// The cinema is beside the bank. 句子相关
"https://img.timelywise.cn/knowledge/semantic/8526FCAE33E59F9F5A0A32EA48A55396.webp?auth_key=1779025233-49429t3bbnsn-0-ee2d65f090a9f737b324c30fa01b1028", // The cinema is beside the bank 图片 / firstFrameUrl

// The bank is beside the park. 句子相关
"https://img.timelywise.cn/knowledge/semantic/A5795E2B071A7926AFC66D0C3970E8D2.webp?auth_key=1779025233-2ef4c0xc53qd-0-d4264f5847d38a722b09b25780d2e258", // The bank is beside the park 图片 / firstFrameUrl

// The park is beside the hotel. 句子相关
"https://img.timelywise.cn/knowledge/semantic/A8820768DE6895F12CEB93D5D4A20148.webp?auth_key=1779025233-vjwf4hvdkwfa-0-c1bd0306657b65a403f13ab6e949beea", // The park is beside the hotel 图片 / firstFrameUrl

// The school is opposite the hospital. 句子相关
"https://img.timelywise.cn/knowledge/semantic/089B7F5A5F84C71ED832D0AB5A926D31.webp?auth_key=1779025233-a4hh3zshm4tq-0-ddf31e6be9f7de2fad9468f06017e48f", // The school is opposite the hospital 图片 / firstFrameUrl

// The hospital is opposite the bus station. 句子相关
"https://img.timelywise.cn/knowledge/semantic/6385904E5F62F5AEFF965DD14433D2D0.webp?auth_key=1779025233-d3c2m3w5c68l-0-69bc9fdff1fad65f4f3bdd779a111a33", // The hospital is opposite the bus station 图片 / firstFrameUrl

// The bus station is opposite the pharmacy. 句子相关
"https://img.timelywise.cn/knowledge/semantic/C677A5C3B59CA6BB01353F0AB90335F7.webp?auth_key=1779025233-jhrj8z92zggd-0-f8669aed87616dee9db9aaafc27663b3", // The bus station is opposite the pharmacy 图片 / firstFrameUrl

// The pharmacy is opposite the school. 句子相关
"https://img.timelywise.cn/knowledge/semantic/78B8AEE6AF467B3FF3FBFAA9B281B0A4.webp?auth_key=1779025233-1khr7azffqlf-0-8805ca15942b8a889e10d4528c22c9d7", // The pharmacy is opposite the school 图片 / firstFrameUrl

// I am in the park. 句子相关
"https://img.timelywise.cn/knowledge/semantic/44C8580BDEE11E36543B49E66B1F0919.webp?auth_key=1779025233-6j37jmlvy676-0-2f849e3f3e1b5c060aea6f3d2f14cd4d", // I am in the park 图片 / firstFrameUrl

// I am in the cinema. 句子相关
"https://img.timelywise.cn/knowledge/semantic/0FC126E5055046600D0B584BB692E68F.webp?auth_key=1779025233-2w3yqy4qk2gf-0-fe0c50eb35298ec769c5b8990446c4fe", // I am in the cinema 图片 / firstFrameUrl

// I am in the hospital. 句子相关
"https://img.timelywise.cn/knowledge/semantic/E48B263C44C6E2DB160D59D96B54459B.webp?auth_key=1779025233-bkwajkbak1w8-0-f1aed20bab18529d482819451a656e65", // I am in the hospital 图片 / firstFrameUrl

// I am in the pharmacy. 句子相关
"https://img.timelywise.cn/knowledge/semantic/BD957D70C3814DBF65C918E6314F6760.webp?auth_key=1779025233-ne788h2j794z-0-dc2098d6997844426b2db0770cd23cd6", // I am in the pharmacy 图片 / firstFrameUrl

// Where is the cinema? 句子相关
"https://img.timelywise.cn/knowledge/semantic/2152411436084DD65AF30D54E3B0FFC0.webp?auth_key=1779025233-lestpcjyu6rf-0-24aec44ed6d42b44e697303b54608675", // Where is the cinema? 图片 / firstFrameUrl

// Where is the park? 句子相关
"https://img.timelywise.cn/knowledge/semantic/C6A3AE12C56CBC174DBAEA52A5163F1E.webp?auth_key=1779025233-mm9xggfc8dkt-0-136896a20eccdd4b51b32470521612f4", // Where is the park? 图片 / firstFrameUrl

// Where is the hospital? 句子相关
"https://img.timelywise.cn/knowledge/semantic/B46FAE8CF19D16D8AE9978F2357E3756.webp?auth_key=1779025233-vzs3t1rjwr2k-0-673439b4348be237e2eaaee3e09defd0", // Where is the hospital? 图片 / firstFrameUrl

// Where is the pharmacy? 句子相关
"https://img.timelywise.cn/knowledge/semantic/8F0DAD00A30CEF5CB115EB4F9A5E7C58.webp?auth_key=1779025233-5muzj6rtsxy0-0-dc5a66cd390d1ae3eae32420ecb5805d", // Where is the pharmacy? 图片 / firstFrameUrl

// Asking for Directions to the Bus Station 文本相关
"https://img.timelywise.cn/knowledge/semantic/C9996FAC9738C5552A990F0F22C3C477.webp?auth_key=1779025232-trkw2u89j9w2-0-cff9280da96d0be7825fec88c3c92115", // Text 1 图片

// A Busy Day of Errands and Activities 文本相关
"https://img.timelywise.cn/knowledge/semantic/E5547E897F5C79762AA8A83408B7F88A.webp?auth_key=1779025232-085jf5m0qfl2-0-984fff55a38a18ddf8cce63d1e8a7f0b", // Text 2 图片

// Asking for Directions to Local Services 文本相关
"https://img.timelywise.cn/knowledge/semantic/8A2D6C3D04553AD197BDA5FF99B8DD2B.webp?auth_key=1779025232-e66deujs6ns6-0-15d2e1e896b976f04411bf180b8b8456", // Text 3 图片

// Our Neighborhood and Favorite Weekend Places 文本相关
"https://img.timelywise.cn/knowledge/semantic/B9F55BCCD4D6416D94F069E0DDADF8EA.webp?auth_key=1779025232-s4wty3vy1nc0-0-68591ac218c4f4a5fd9df3e274b9a7b4", // Text 4 图片

// A Day at the Cinema and Bookstore 文本相关
"https://img.timelywise.cn/knowledge/semantic/E04253000EE0C69B23703123A18F9ADE.webp?auth_key=1779025232-1jz5rnbnz25f-0-13dc7b529007e99f34beedcde6ba51d9", // Text 5 图片

// K-pop Teen Dreams 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/E86532DE9B804DF6AA32219795F49994.webp?auth_key=1779025232-95k1f297wdzr-0-303bfe956e9e49fef4d51c60dbc11019", // Song 1 图片

// Explore Our World 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/33C5E8DB7E019D1F27215D408466D567.webp?auth_key=1779025232-3hdxwz9v0172-0-129f4716b3be0f260f2d6b333c7cea64", // Song 2 图片

// Study Time Melody 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/C0C2FEF1E135E9646BB71EE13C582918.webp?auth_key=1779025232-rnhyfwdqplwf-0-4b3d7e69a7e56c3dd770b987933cd9d5", // Song 3 图片

// Celebration in Town 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/86D7A5F3965A2EA0E87308440D2491DD.webp?auth_key=1779025232-tv58xxqyza77-0-ddebd433e6b738b935455721fd4e3c15", // Song 4 图片

// Latin Dance Party 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/398C2B4F4D474E42FE90B97B1E8E3893.webp?auth_key=1779025232-bezxlzz3lzqe-0-e965a55a57f69561d4fbd77712653499", // Song 5 图片

// Helpful Hands 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/50E21BABF4601DC7AD17D1B9A99FFD8A.webp?auth_key=1779025232-t7x7yyej52yb-0-f74171dfb5e68fb5a570573e5a02e07d", // Song 6 图片

// Epic Community Journey 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/4F6D8F3122AA7712D3B2C53BE414B4F9.webp?auth_key=1779025232-7kkjqj0ejugs-0-817608468203a7303d31f79d9881098f", // Song 7 图片

// Healthy Community 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/3EA46392108C0180F4EC0F1012FA39EA.webp?auth_key=1779025232-y778ea2reslv-0-beda4a2f93e35eda209ef7f63611ce5e", // Song 8 图片

// Relaxing Reggae Rhythms 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/741F56051539DD77C5012FBD02444BFC.webp?auth_key=1779025232-7v97509l2r45-0-15a36b6650f22684aec8ce2e0128a8c8", // Song 9 图片

// Playtime Adventures 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/061F840B15413DC0D837BFDFD1875B67.webp?auth_key=1779025232-2s10kx0tw8xg-0-cd1bf0209919428cf714f1801e02c8d1", // Song 10 图片

// Marching Through Town 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/359B44580CF09CEDBEA009DF0F5FB5DB.webp?auth_key=1779025232-smnlshwwzcn5-0-bcdae5cdb35ec98286cbd68201676fed", // Song 11 图片

// Friends Together 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/D9F292A7A074E8F6F04622AF9721B825.webp?auth_key=1779025232-rg0xvkhxrgk8-0-989c2b2b1898338e3a771f49e91a99f9", // Song 12 图片

// Kung Fu Adventure 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/EFA002D6CA43025BD0153B08A4F7F2CA.webp?auth_key=1779025232-w83agqv5lylp-0-baf5ac48ff459fd37d986a13e4255061", // Song 13 图片

// School Day Fun 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/874615DAF25596EFDFE7B6CADAF8C90B.webp?auth_key=1779025232-dhz5kr1f6vb2-0-aa39b560956bee5cf6ec9d9aefb34a0b", // Song 14 图片

// My Daily Journey 歌曲相关
"https://img.timelywise.cn/knowledge/semantic/0BF258D6333A076A879AA0379CE4DBD3.webp?auth_key=1779025232-tnctyfyp6a8w-0-687971dd24e2a44a515007798150aad9", // Song 15 图片

// Where is the bank? 句子相关
"https://img.timelywise.cn/knowledge/semantic/6438DDA95CE0CE8736EF748EF5D56F68.webp?auth_key=1779025233-6qtbs6nyquvq-0-c29b2c01aa69b70abeeb29a3a7d65e90", // Where is the bank? 图片 / firstFrameUrl

// Where is the hotel? 句子相关
"https://img.timelywise.cn/knowledge/semantic/AD72468E6097AE792C4140A7E9249D4A.webp?auth_key=1779025233-3sh2y76qzr7r-0-eb1186de1c454f10cd62a3915f43ae76", // Where is the hotel? 图片 / firstFrameUrl

// I am beside the bank. 句子相关
"https://img.timelywise.cn/knowledge/semantic/DCF4B961AC612A8C2B6BF403093407E7.webp?auth_key=1779025233-fw88xqh8v6wf-0-d848dfbd452633aa6eb61ee894d1a907", // I am beside the bank 图片 / firstFrameUrl

// I am opposite the hotel. 句子相关
"https://img.timelywise.cn/knowledge/semantic/FA398EFAF63EA6FE310FA1F68A377C7A.webp?auth_key=1779025233-sbndt55u8n95-0-c39038950624b6eca1a165e80a85d4df", // I am opposite the hotel 图片 / firstFrameUrl

// The shopping mall is in front of the cinema. 句子相关
"https://img.timelywise.cn/knowledge/semantic/648116C21A6B1E4FC09763F22046161C.webp?auth_key=1779025233-er2paqld91t1-0-a7cb638622896cd001dae5faefa4b98d", // The shopping mall is in front of the cinema 图片 / firstFrameUrl

];

class CacheTestPage extends StatefulWidget {
  const CacheTestPage({super.key});

  @override
  State<CacheTestPage> createState() => _CacheTestPageState();
}

class _CacheTestPageState extends State<CacheTestPage> {
  String _statusMessage = '';
  int _imageCacheSize = 0;
  int _totalCacheSize = 0;
  

  @override
  void initState() {
    super.initState();
    _updateCacheInfo();
  }
  

  Future<void> _updateCacheInfo() async {
    final imageSize = await ResourceCacheManager.instance.getCacheSizeBytes(ResourceType.image);
    final totalSize = await ResourceCacheManager.instance.getAllCacheSizeBytes();
    setState(() {
      _imageCacheSize = imageSize;
      _totalCacheSize = totalSize;
    });
  }

  String _formatBytes(int bytes) {
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(2)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(2)} MB';
  }

  Future<void> _clearAllCache() async {
    await ResourceCacheManager.instance.clearAll();
    await _updateCacheInfo();
    setState(() {
      _statusMessage = '已清空所有缓存';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Column(
        children: [
          // 缓存信息卡片
          Card(
            margin: const EdgeInsets.all(10),
            child: Wrap(
              children: [
                Text(
                  '缓存信息',
                  style: Theme.of(context).textTheme.titleMedium,
                ),
                const SizedBox(width: 8),
                Text('图片缓存: ${_formatBytes(_imageCacheSize)}'),
                const SizedBox(width: 8),
                Text('总缓存: ${_formatBytes(_totalCacheSize)}'),
                const SizedBox(width: 8),
                Text('图片数量: ${testImageUrls.length}'),
                SizedBox(width: 10,),
                if (_statusMessage.isNotEmpty) ...[
                  const SizedBox(width: 8),
                  Text(
                    _statusMessage,
                    style: TextStyle(color: Colors.green[700]),
                  ),
                ],
                Row(
                  children: [
                    ElevatedButton.icon(
                      onPressed: _clearAllCache,
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('清空全部'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[100],
                      ),
                    ),
                    ElevatedButton.icon(
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('获取第一个图片信息'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[100],
                      ),
                      onPressed: () async{
                        CachedResource? resource = await ResourceCacheManager.instance.getResourceInfoByUrl(testImageUrls.first);
                        print(resource?.toMap());
                      },
                    ),

                    ElevatedButton.icon(
                      icon: const Icon(Icons.delete_forever),
                      label: const Text('缓存一个音频'),
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red[100],
                      ),
                      onPressed: () async{
                        File? resource = await ResourceCacheManager.instance.getOrDownload(
                          "https://track.timelywise.cn/knowledge/mixed/3CEAB8AB232D25EA6456EBCD7B3E814D.mp3?auth_key=1779025233-6c4tt0c0dssa-0-8e8095918585eae11dad293cfb86072f", 
                          ResourceType.audio);
                        print(resource.path);
                      },
                    ),

                    IconButton(
                      icon: const Icon(Icons.refresh),
                      onPressed: () {
                        _updateCacheInfo();
                        setState(() {});
                      },
                      tooltip: '刷新',
                    ),
                  ],
                ),
              ],
            ),
          ),
          
          Expanded(
            child: SingleChildScrollView(
              child: Wrap(
                children: testImageUrls.map((url) {
                  return Container(
                    width: 200,
                    height: 200,
                    child: _ImageCard(
                      url: url,
                      onCached: _updateCacheInfo,
                    ),
                  );
                }).toList(),
              ),
            ),
          ),

        ],
      ),
    );
  }
}

class _ImageCard extends StatelessWidget {
  final String url;
  final VoidCallback? onCached;

  const _ImageCard({required this.url, this.onCached});

  @override
  Widget build(BuildContext context) {
    return Card(
      clipBehavior: Clip.antiAlias,
      child: Stack(
        fit: StackFit.expand,
        children: [
          // 使用 CachedImage Widget
          CachedImage(
            url: url,
            fit: BoxFit.cover,
            errorWidget: Container(
              color: Colors.red[100],
              child: const Center(
                child: Icon(Icons.error, color: Colors.red, size: 40),
              ),
            ),
          ),
          
          // URL 标签
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              color: Colors.black54,
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              child: SelectableText(
                Uri.parse(url).pathSegments.last,
                maxLines: 1,
                style: const TextStyle(color: Colors.white, fontSize: 10),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
