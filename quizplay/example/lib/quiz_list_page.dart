import 'dart:async';
import 'dart:convert';

import 'package:dio/dio.dart';

import 'package:example/theme/theme.dart';
import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:quiz_play/models/eval_words_request_parameter_model.dart';
import 'package:quiz_play/models/eval_words_result_model.dart';
import 'package:quiz_play/models/oral_evaluation_config.dart';
import 'package:quiz_play/models/quiz_operation_steps_model.dart';
import 'package:quiz_play/models/quiz_play_show_config.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/language_config.dart';
import 'package:quiz_play/utils/utils.dart';
import 'package:ui_essentials/ui_essentials.dart';

import 'theme/theme_utils.dart';
import 'utils/theme_data_utils.dart';

class QuizListPage extends StatefulWidget {
  const QuizListPage({super.key});

  @override
  State<QuizListPage> createState() => _QuizListPageState();
}

class _QuizListPageState extends State<QuizListPage> {
  List<QuizModel> quizPlayTestData = [];

  QuizDeformationModel deformationData = QuizDeformationModel();


  final StreamController<QuizStateType> stateController = StreamController<QuizStateType>.broadcast();

  int quizIndex = 0;

  int previousQuizIndex = 0;

  bool isDark = true;

  List<QuizLettersModel> quizLetterAudioList = [];

  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey();

  double fontSizeMultiple = 1.0;

  @override
  void initState() {
    super.initState();
    getLetterAudioData();
    getData();
  }

  final Dio _dio = Dio();

  Future<void> getLetterAudioData() async{
    try {
      final response = await _dio.get(
        "http://api-demo.timelywise.cn/accounts/resource/common/config",
      );
      if (response.statusCode != 200) return;
      Map<String, dynamic> jsonResponse = response.data is String 
          ? jsonDecode(response.data) 
          : response.data;
      if (jsonResponse.isEmpty) return;
      if (jsonResponse['code'] != 200) return;
      Map<String, dynamic> serviceResp = jsonResponse['data'];
      List? respList = serviceResp['letters'];
      if (respList == null) return;
      for (var item in respList) {
        QuizLettersModel model = QuizLettersModel.fromJson(item);
        quizLetterAudioList.add(model);
      }
      if (mounted) setState(() {});
    } catch (e) {
      print('getLetterAudioData error: $e');
    }
  }


  Future<void> getData() async {
    // quizPlayTestData.add(QuizModel(type: ExerciseType.PRONUNCIATION_ASSESSMENT));
    // deformationData.data = QuizModel(type: ExerciseType.PRONUNCIATION_ASSESSMENT);
    // deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
    // if (mounted) setState(() {});

    try {
      final response = await _dio.get(
        "https://api-demo.timelywise.cn:443/course/exercise/template/example/list",
      );
      if (response.statusCode != 200) return;
      Map<String, dynamic> jsonResponse = response.data is String 
          ? jsonDecode(response.data) 
          : response.data;
      if (jsonResponse.isEmpty) return;
      if (jsonResponse['code'] != 200) return;
      Map<String, dynamic> serviceResp = jsonResponse['data'];
      List? respList = serviceResp['list'];
      if (respList == null) return;
      for (var item in respList) {
        // print(item);
        QuizModel model = QuizModel.fromJson(item['exercise']);
        quizPlayTestData.add(model);
      }
      if(quizPlayTestData.isNotEmpty){
        deformationData.data = quizPlayTestData.first;
        deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
      }
      if (mounted) setState(() {});
    } catch (e) {
      print('getData error: $e');
    }
  }


  void onFinish(QuizLogModel log) {
    if (quizIndex >= quizPlayTestData.length - 1) {
      Navigator.of(context).pop();
      return;
    }
    previousQuizIndex = quizIndex;
    quizIndex++;

    deformationData.deformation = null;
    deformationData.data = quizPlayTestData[quizIndex];
    deformationData.inputModelIndex = 0;
    deformationData.displayIndex = 0;
    deformationData.optionNumberIndex = 0;
    deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
    if(mounted) setState(() {});
    
  }

  void changeQuizIndex(int i) async{
    quizIndex = i;
    deformationData.deformation = null;
    deformationData.data = quizPlayTestData[quizIndex];
    deformationData.inputModelIndex = 0;
    deformationData.displayIndex = 0;
    deformationData.optionNumberIndex = 0;
    deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
    if (mounted) setState(() {});
    
  }

  Future<EvalWordsResultModel?> onEvalObtainWordData(EvalWordsRequestParameterModel reqData) async{
    Map<String, dynamic> reqDataMap = reqData.toJson();
    print(reqDataMap);

    try {
      final response = await _dio.post(
        "https://api-demo.timelywise.cn:443/languages/en/content/sentence/content/ipa/list",
        data: reqDataMap,
        options: Options(
          headers: {'Content-Type': 'application/json; charset=utf-8'},
        ),
      );
      
      if (response.statusCode != 200) return null;
      
      Map<String, dynamic> jsonResponse = response.data is String 
          ? jsonDecode(response.data) 
          : response.data;
      if (jsonResponse.isEmpty) return null;
      if (jsonResponse['code'] != 200) return null;
      Map<String, dynamic> serviceResp = jsonResponse['data'];
      print(serviceResp);
      return EvalWordsResultModel.fromJson(serviceResp);
    } catch (e) {
      print('onEvalObtainWordData error: $e');
      return null;
    }
  }




  void showListWindow(BuildContext context) {
    showCupertinoDialog(
      context: context,
      builder: (context) {
        return GestureDetector(
          onTap: () => Navigator.pop(context),
          child: Material(
            color: Colors.black.withOpacity(0.5),
            child: Center(
              child: SingleChildScrollView(
                padding: EdgeInsets.symmetric(horizontal: 100.wMin, vertical: 100.wMin),
                child: Wrap(
                  spacing: 40.wMin,
                  runSpacing: 40.wMin,
                  children: List.generate(quizPlayTestData.length, (index) {
                    return GestureDetector(
                      onTap: () {
                        Navigator.pop(context);
                        changeQuizIndex(index);
                      },
                      child: Container(
                        width: 150.wMin,
                        height: 150.wMin,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: quizIndex == index ? Colors.orange : Colors.white,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Text(
                          "${index + 1}",
                          style: TextStyle(
                            fontSize: 80.wMin,
                            fontWeight: FontWeight.bold,
                            color: quizIndex == index ? Colors.white : Colors.black,
                          ),
                        ),
                      ),
                    );
                  }),
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    // if (quizPlayTestData.isEmpty) return Container();
    Widget buildSwitcher(String name, bool value, bool show, void Function(bool value)? onChanged){
      return Visibility(
        visible: show,
        child: Row(
          children: [
            Text(name),
            Switch(
              value: value,
              onChanged: onChanged,
            ),
          ],
        ),
      );
    }


    return Scaffold(
      backgroundColor: Colors.black,
      body: Scaffold(
        backgroundColor: Colors.transparent,
        key: scaffoldKey,
        endDrawer:  Container(
          width: 600.ww,
          color: Colors.white,
          child: SingleChildScrollView(
            child: Column(
              children: [
            
                ...List.generate((deformationData.deformation?.dislays.length??0), (index){
                  return TextButton(
                    child: Text(
                      "题干=${deformationData.deformation?.dislays[index].stemName}，选项=${deformationData.deformation?.dislays[index].optionName}",
                    ),
                    onPressed: () {
                      deformationData.displayIndex = index;
                      deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                      if(mounted) setState(() {});
                    },
                  );
                }),
            
                buildSwitcher(
                  "预先学习", 
                  deformationData.deformation?.preTeaching??false,
                  deformationData.deformation?.showPreTeachingSwitcher??false,
                  (value){
                    deformationData.deformation?.preTeaching = value;
                    deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                    if(mounted) setState(() {});
                  },
                ),
            
                Opacity(
                  opacity: (deformationData.deformation?.stemSwitcherReasonable??true) ? 1 : 0.5,
                  child: buildSwitcher(
                    "题干音频", 
                    deformationData.deformation?.stemAudio??false,
                    deformationData.deformation?.showStemAudioSwitcher??false,
                    (value){
                      deformationData.deformation?.stemAudio = value;
                      deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                      if(mounted) setState(() {});
                    },
                  ),
                ),
            
                Opacity(
                  opacity: (deformationData.deformation?.optionSwitcherReasonable??true) ? 1 : 0.5,
                  child: buildSwitcher(
                    "选项音频", 
                    deformationData.deformation?.optionAudio??false,
                    deformationData.deformation?.showOptionAudioSwitcher??false,
                    (value){
                      deformationData.deformation?.optionAudio = value;
                      deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                      if(mounted) setState(() {});
                    },
                  ),
                ),
            
                buildSwitcher(
                  "问题音频", 
                  deformationData.deformation?.questionAudio??false,
                  deformationData.deformation?.showQuestionAudioSwitcher??false,
                  (value){
                    deformationData.deformation?.questionAudio = value;
                    deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                    if(mounted) setState(() {});
                  },
                ),
            
                buildSwitcher(
                  "逐句", 
                  deformationData.deformation?.followSentence??false,
                  deformationData.deformation?.showFollowSentenceSwitcher??false,
                  (value){
                    deformationData.deformation?.followSentence = value;
                    deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                    if(mounted) setState(() {});
                  },
                ),
            
                Visibility(
                  visible: deformationData.deformation?.showOptionNumber??false,
                  child: Row(
                    children: List.generate((deformationData.deformation?.optionNumbers.length??0), (index){
                      return TextButton(
                        child: Text("选项数量${deformationData.deformation?.optionNumbers[index]}"),
                        onPressed: () {
                          deformationData.optionNumberIndex = index;
                          deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                          if(mounted) setState(() {});
                        },
                      );
                    }),
                  ),
                ),

                Visibility(
                  visible: deformationData.deformation?.showStemNumber??false,
                  child: Row(
                    children: List.generate((deformationData.deformation?.stemNumbers?.length??0), (index){
                      return TextButton(
                        child: Text("题干数量${deformationData.deformation?.stemNumbers?[index]}"),
                        onPressed: () {
                          deformationData.stemNumberIndex = index;
                          deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                          if(mounted) setState(() {});
                        },
                      );
                    }),
                  ),
                ),
            
                Visibility(
                  visible: deformationData.deformation?.showInputMode??false,
                  child: Row(
                    children: List.generate((deformationData.deformation?.inputModes.length??0), (index){
                      return TextButton(
                        child: Text("${deformationData.deformation?.inputModes[index].name}"),
                        onPressed: () {
                          deformationData.inputModelIndex = index;
                          deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                          if(mounted) setState(() {});
                        },
                      );
                    }),
                  ),
                ),

                Visibility(
                  visible: (deformationData.deformation?.breakdownLevels??[]).isNotEmpty,
                  child: Row(
                    children: List.generate((deformationData.deformation?.breakdownLevels?.length??0), (index){
                      return TextButton(
                        child: Text("${deformationData.deformation?.breakdownLevels?[index].name}"),
                        onPressed: () {
                          deformationData.breakdownLevelIndex = index;
                          // deformationData = DeformationDataUtils.getQuizData(deformationData)??QuizDeformationModel();
                          if(mounted) setState(() {});
                        },
                      );
                    }),
                  ),
                ),
            
            
            
            
            
                
              ],
            ),
          ),
        ),
        
        appBar: AppBar(
          toolbarHeight: 120.wMin,
          backgroundColor: Colors.white.withValues(alpha: 0.1),
          foregroundColor: Colors.transparent,
          surfaceTintColor: Colors.transparent,
          shadowColor: Colors.transparent,
          elevation: 0,
          iconTheme: const IconThemeData(color: Colors.white),
          clipBehavior: Clip.none,
          centerTitle: true,
          title: Visibility(
            visible: quizPlayTestData.isNotEmpty,
            child: Text(
              quizPlayTestData.isEmpty ? "" : quizPlayTestData[quizIndex].type??"",
              style: const TextStyle(
                fontSize: 18,
                color: Colors.white,
              ),
            ),
          ),
          actions: [

            // SizedBox(
            //   width: 200.wMin,
            //   child: Slider(
            //     value: fontSizeMultiple, 
            //     min: 1.0,
            //     max: 1.5,
            //     divisions: 10,
            //     label: fontSizeMultiple.toStringAsFixed(2),
            //     onChanged: (value){
            //       fontSizeMultiple = value;
            //       if(mounted) setState(() {});
            //     },
            //   ),
            // ),

            IconButton(
              icon: Icon(Icons.format_list_numbered, color: Colors.white, size: 60.wMin),
              onPressed: () {
                showListWindow(context);
              },
            ),
            IconButton(
              icon: Icon(Icons.settings, color: Colors.white, size: 60.wMin),
              onPressed: () {
                scaffoldKey.currentState?.openEndDrawer();
              },
            ),
            IconButton(
              icon: Icon(Icons.pause, color: Colors.white, size: 80.wMin),
              onPressed: () {
                stateController.add(QuizStateType.pauseAllState);
              },
            ),
            IconButton(
              icon: Icon(Icons.play_arrow, color: Colors.white, size: 60.wMin),
              onPressed: () {
                stateController.add(QuizStateType.resumeAllState);
              },
            ),
            IconButton(
              icon: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.white, size: 60.wMin),
              onPressed: () {
                isDark = !isDark;
                ThemeUtils.changeTheme(!isDark ? AppThemeKey.light.value : AppThemeKey.dark.value);
                setState(() {});
              },
            ),
          ],
        ),

        body: AnimatedSwitcher(
          duration: const Duration(milliseconds: 200),
          transitionBuilder: (child, animation) {
            final currentIndex = quizIndex;
            final isNewWidget = child.key == ValueKey(currentIndex);
            Animation<Offset> slide = Tween<Offset>(
              begin: Offset(0, previousQuizIndex > currentIndex ? -1 : 1),
              end: Offset.zero,
            ).animate(animation);
            Animation<double> slideFade = Tween<double>(begin: 0, end: 1).animate(animation);
            if (!isNewWidget) {
              slide = Tween<Offset>(
                begin: Offset(0, previousQuizIndex > currentIndex ? 1 : -1),
                end: Offset.zero,
              ).animate(animation);
              slideFade = Tween<double>(begin: 0, end: 1).animate(animation);
            }
            return FadeTransition(
              opacity: slideFade,
              child: SlideTransition(position: slide, child: child),
            );
          },
          child: Container(
            // margin: EdgeInsets.only(top: 200),
            color: AppTheme.cBgSolid.color,
            child: Theme(
              data: ThemeData().copyWith(
                textTheme: ThemeData().textTheme.apply(fontFamily: "LangWiseFont"),
              ),
              child: DefaultTextStyle(
                style: const TextStyle(fontFamily: "LangWiseFont"),
                child: QuizPlayWidget(
                  stateController: stateController,
                  key: ValueKey(deformationData.deformationData),
                  data: deformationData.deformationData,
                  letters: quizLetterAudioList,
                  // type: pageList[quizIndex],
                  listener: QuizPlayListener(
                    onFinish: onFinish,
                    onEvalObtainWordData: onEvalObtainWordData,
                    onAudioSourceStatus: (success, errorEvent, successEvent) {
                      print("----- onSourceNetworkStatus: $success, $errorEvent, $successEvent");
                    },
                  ),
                  isDemo: false,
                  playSpeed: 1.0,
                  oralEvaluationConfig: const OralEvaluationConfig(
                    appkey: "1755676414000573",
                    secretkey: "99183bb782f5a5e52879c09418655a44",
                    // hideResultAutoEnd: true,
                    // isJudgeScore: false,
                  ),
                  showConfig: const QuizPlayShowConfig(
                    showGloss: true,
                  ),
                  languageConfig: const LanguageConfig(
                    learningLang: "en",
                    localLang: "zh",
                    learningLangShowSetting: "",
                  ),
                  quizPlayStyle: ThemeDataUtils.getStyle(),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}


class PracticeQuestionsIndicatorsData{
  /// 是否已经完成过
  bool isFinish;
  GlobalKey key;
  /// 0=新学 1=第n次练习 2=第n次记忆
  int type;
  /// type=1/2的时候的n
  int typeCount;
  PracticeQuestionsIndicatorsData({
    this.isFinish = false,
    required this.key,
    this.type = 0,
    this.typeCount = 0,
  });
}