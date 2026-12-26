
import 'dart:async';

import 'package:flutter/material.dart';
import 'package:quiz_play/models/quiz_play_show_config.dart';
import 'package:quiz_play/quiz_play.dart';
import 'package:quiz_play/utils/language_config.dart';
import 'package:ui_essentials/ui_essentials.dart';

import 'demo_json/phrase_dock_json.dart';
import 'demo_json/sentence_construction_json.dart';
import 'demo_json/sentence_contrast_json.dart';
import 'demo_json/sentence_pair_fork_json.dart';
import 'demo_json/sentence_pair_json.dart';
import 'demo_json/sentence_pyramid_json.dart';
import 'demo_json/word_morph_assemble_json.dart';
import 'demo_json/word_morph_swap_json.dart';
import 'theme/theme.dart';
import 'theme/theme_utils.dart';
import 'utils/theme_data_utils.dart';

class MewQuizPage extends StatefulWidget {
  const MewQuizPage({super.key});

  @override
  State<MewQuizPage> createState() => _MewQuizPageState();
}

class _MewQuizPageState extends State<MewQuizPage> {



  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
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
      ),
      body: Container(
        width: double.infinity,
        alignment: Alignment.center,
        child: SingleChildScrollView(
          child: Column(
            spacing: 16,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildTapWidget(
                title: "句子拨盘",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(sentenceConstructionJson),
                      );
                    },
                  ));
                },
              ),
              _buildTapWidget(
                title: "句子金字塔",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(sentencePyramidJson),
                      );
                    },
                  ));
                },
              ),
              _buildTapWidget(
                title: "配句连连看",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(sentencePairJson),
                      );
                    },
                  ));
                },
              ),
              _buildTapWidget(
                title: "配句分叉",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(sentencePairForkJson),
                      );
                    },
                  ));
                },
              ),
              
              _buildTapWidget(
                title: "句子对照(递进连续)",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(sentenceContrastJson),
                      );
                    },
                  ));
                },
              ),
          
              _buildTapWidget(
                title: "句子对照(同义共用)",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(synonymJson),
                      );
                    },
                  ));
                },
              ),

              _buildTapWidget(
                title: "句子对照(对立/换挡/近义)",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(opposeJson),
                      );
                    },
                  ));
                },
              ),

              _buildTapWidget(
                title: "构词拼回",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(wordMorphAssembleJson),
                      );
                    },
                  ));
                },
              ),

              _buildTapWidget(
                title: "构词换件",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(wordMorphSwapJson),
                      );
                    },
                  ));
                },
              ),

              _buildTapWidget(
                title: "短语构句",
                onTap: () {
                  Navigator.push(context, MaterialPageRoute(
                    builder: (context) {
                      return MewQuizItemPage(
                        data: QuizModel.fromJson(phraseDockJson),
                      );
                    },
                  ));
                },
              ),
          
            ],
          ),
        ),
      ),

    );
  }

  Widget _buildTapWidget({
    required String title,
    void Function()? onTap,
  }){
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: 800.wMin,
        height: 100.wMin,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          borderRadius: BorderRadius.circular(20.wMin),
          color: Colors.deepOrange,
        ),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 60.wMin,
            color: Colors.white,
          ),
        ),
      ),
    );
  }

}


class MewQuizItemPage extends StatefulWidget {
  final QuizModel data;
  const MewQuizItemPage({super.key, required this.data});

  @override
  State<MewQuizItemPage> createState() => _MewQuizItemPageState();
}

class _MewQuizItemPageState extends State<MewQuizItemPage> {
  bool isDark = true;
  final StreamController<QuizStateType> stateController = StreamController<QuizStateType>.broadcast();
  
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        title: Text(
          widget.data.type??"",
          style: TextStyle(
            fontSize: 32.wMin,
            color: Colors.white,
          ),
        ),
        toolbarHeight: 120.wMin,
        backgroundColor: Colors.white.withValues(alpha: 0.1),
        foregroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        shadowColor: Colors.transparent,
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
        clipBehavior: Clip.none,
        centerTitle: true,
        actions: [
          IconButton(
            icon: Icon(isDark ? Icons.dark_mode : Icons.light_mode, color: Colors.white, size: 60.wMin),
            onPressed: () {
              isDark = !isDark;
              ThemeUtils.changeTheme(!isDark ? AppThemeKey.light.value : AppThemeKey.dark.value);
              setState(() {});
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
        ],
      ),
      body: Container(
        color: AppTheme.cBgSolid.color,
        child: Theme(
          data: ThemeData().copyWith(
            textTheme: ThemeData().textTheme.apply(fontFamily: "LangWiseFont"),
          ),
          child: DefaultTextStyle(
            style: const TextStyle(fontFamily: "LangWiseFont"),
            child: QuizPlayWidget(
              data: widget.data,
              stateController: stateController,
              isDemo: false,
              playSpeed: 1.0,
              showConfig: const QuizPlayShowConfig(
                showGloss: true,
              ),
              languageConfig: const LanguageConfig(
                learningLang: "en",
                localLang: "zh",
                learningLangShowSetting: "zh",
              ),
              quizPlayStyle: ThemeDataUtils.getStyle(),
              listener: QuizPlayListener(
                onFinish: (log) {
                  Navigator.pop(context);
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}