

import 'package:flutter/material.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/play_icon_button.dart';
import '../models/quiz_play_style.dart';
import '../models/sheng_tong_response_model.dart';
import '../utils/config.dart';
import '../utils/oral_evaluation_utils.dart';
import 'sentence_evaluation.dart';

class SentenceEvaluationResultTableModel{
  /// 音标
  final String? phonetic;

  /// 实际发音
  final String? actual;

  /// 发音判断 [OralEvaluationResultPronunciationEnum] 
  final String? judgment;

  ///分数
  final int? score;

  /// 音频开始时间
  final int? start;

  /// 音频结束时间
  final int? end;

  /// 系统标准音频url
  final String? sysAudioUrl;

  /// 系统标准音频文件url
  final String? sysAudioFilePath;

  SentenceEvaluationResultTableModel({
    this.phonetic,
    this.actual,
    this.judgment,
    this.score,
    this.start,
    this.end,
    this.sysAudioUrl,
    this.sysAudioFilePath,
  });
}



class SentenceEvaluationResultWidget extends StatefulWidget {
  /// 总分
  final int totalScore;
  /// 回放录音的回调
  final Future<void> Function()? onPlayAudio;
  /// 播放单词音频的回调
  final Future<void> Function(ShengTongResponseModelResultWordsSpan? span)? onPlayWordAudio;
  /// 点击表格单元的回调
  final void Function(int colum, int row, SentenceEvaluationResultTableModel data)? onTapTableItem;
  /// 表格列表
  final List<SentenceEvaluationResultTableModel> tableList;
  /// 发音百分比
  final double? pronunciationPercent;
  /// 流畅度百分比
  final double? fluencyPercent;
  /// 完整性百分比
  final double? completenessPercent;
  /// 语速 多少词/分钟
  final int? speed;
  /// 单词信息
  final SentenceEvaluationWordModel? wordData;
  /// 题型测试前缀。
  final String? testType;

  const SentenceEvaluationResultWidget({
    super.key, 

    required this.totalScore,
    this.onPlayAudio,
    this.onPlayWordAudio,
    this.onTapTableItem,
    required this.tableList,
    this.pronunciationPercent,
    this.fluencyPercent,
    this.completenessPercent,
    this.speed,
    this.wordData,
    this.testType,
  });

  @override
  State<SentenceEvaluationResultWidget> createState() => _SentenceEvaluationResultWidgetState();
}

class _SentenceEvaluationResultWidgetState extends State<SentenceEvaluationResultWidget> {
  bool isPlaying = false;

  bool wordIsPaying = false;

  /// 回放录音
  Future<void> _playAudio() async{
    isPlaying = true;
    if(mounted) setState(() {});
    await widget.onPlayAudio?.call();
    isPlaying = false;
    if(mounted) setState(() {});
  }

  Future<void> playWordAudio() async{
    wordIsPaying = true;
    if(mounted) setState(() {});

    await widget.onPlayWordAudio?.call(widget.wordData?.wordData?.span);
    
    wordIsPaying = false;
    if(mounted) setState(() {});
  }


  @override
  Widget build(BuildContext context) {

    return Container(
      width: 715.wMin,
      padding: EdgeInsets.only(top: 24.wMin, left: 24.wMin, right: 24.wMin),
      decoration: BoxDecoration(
        color: QuizPlayConfig.of(context).quizPlayStyle.cBgSecondary,
        borderRadius: BorderRadius.vertical(top: Radius.circular(24.wMin))
      ),
      child: Column(
        children: [
          _buildTitleWidget(),
          SizedBox(height: 16.wMin),
          _buildProgressListWidget(),
          SizedBox(height: 24.wMin),
          Expanded(
            child: _buildBodyTableWidget(),
          ),
        ],
      ),
    );
  }

  /// 发音 流畅 完整 百分比
  Widget _buildProgressListWidget(){
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildProgressItemWidget("发音", widget.pronunciationPercent),
        _buildProgressItemWidget("流畅", widget.fluencyPercent),
        _buildProgressItemWidget("完整", widget.completenessPercent),

        Text.rich(TextSpan(
          style: TextStyle(
            fontSize: 24.wMin,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w400,
          ),
          children: [
            const TextSpan(text: "语速"),
            TextSpan(
              text: "  ${widget.speed??0}",
              style: TextStyle(
                fontSize: 24.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w500,
              ),
            ),
            TextSpan(
              text: "词/分钟",
              style: TextStyle(
                fontSize: 20.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextTertiary,
                fontWeight: FontWeight.w400,
              ),
            ),
          ],
        )),
      ],
    );
  }

  Widget _buildProgressItemWidget(String name, double? value){
    if(value == null) return Container();
    return Row(
      children: [
        Text(
          name,
          style: TextStyle(
            fontSize: 24.wMin,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w400,
          ),
        ),
        SizedBox(width: 10.wMin),
        Expanded(
          child: LinearProgressIndicator(
            value: value / 100,
            backgroundColor: QuizPlayConfig.of(context).quizPlayStyle.cBgQuaternary,
            color: QuizPlayConfig.of(context).quizPlayStyle.cBgBrand,
            borderRadius: BorderRadius.circular(999),
            minHeight: 12.wMin,
            valueColor: AlwaysStoppedAnimation(QuizPlayConfig.of(context).quizPlayStyle.cBgBrand),
          ),
        ),
        SizedBox(width: 10.wMin),
        Text(
          "${value.toStringAsFixed(0)}%",
          style: TextStyle(
            fontSize: 24.wMin,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
            fontWeight: FontWeight.w400,
          ),
        ),
      ],
    );
  }



  Widget _buildTitleWidget(){
    
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              "总分",
              style: TextStyle(
                fontSize: 28.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextSecondary,
                fontWeight: FontWeight.w400,
              ),
            ),
            Text(
              widget.totalScore.toString(),
              style: TextStyle(
                fontSize: 72.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w600,
                height: 1.25,
              ),
            ),
          ],
        ),
        TapScaleWidget(
          onTap: () {
            _playAudio();
          },
          testId: '${widget.testType}_play_audio_button',
          testLabel: '回放录音',
          scale: 1.01,
          child: Container(
            padding: EdgeInsets.only(
              left: 12.wMin,
              top: 11.wMin,
              bottom: 11.wMin,
              right: 24.wMin,
            ),
            decoration: BoxDecoration(
              color: Colors.transparent,
              borderRadius: BorderRadius.circular(999),
              border: Border.all(width: 2.wMin, color: QuizPlayConfig.of(context).quizPlayStyle.cBgBrand),
            ),
            child: Row(
              spacing: 12.wMin,
              mainAxisSize: MainAxisSize.min,
              children: [
                PlayIconButton(
                  playing: isPlaying,
                  size: 60.wMin,
                ),
                Text(
                  "回放录音",
                  style: TextStyle(
                    fontSize: 24.wMin,
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                    fontWeight: FontWeight.w600,
                  ),
                )
              ],
            ),
          ),
        ),
      ],
    );
  }


  Widget _buildBodyTableWidget(){
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: 12.wMin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12.wMin)),
        color: QuizPlayConfig.of(context).quizPlayStyle.cBgTertiary,
      ),
      child: Column(
        children: [
          _buildTableWordTitleWidget(),
          Visibility(
            visible: widget.tableList.isNotEmpty,
            child: _buildTableHeaderWidget(),
          ),
          Expanded(
            child: ListView.separated(
              itemCount: widget.tableList.length,
              padding: EdgeInsets.only(
                left: 12.wMin, 
                right: 12.wMin,
                bottom: MediaQuery.of(context).padding.bottom + 100.wMin,
              ),
              separatorBuilder: (context, index) {
                return Container(height: 1.wMin, color: QuizPlayConfig.of(context).quizPlayStyle.cBorderSecondary);
              },
              itemBuilder: (context, index) {
                return _buildTableBodyItemWidget(widget.tableList[index], index);
              },
            ),
          ),
        ],  
      ),
    );
  }

  Widget _buildTableWordTitleWidget(){
    
    String? wordIpa = widget.wordData?.standardData?.contentIpa?.ipa;

    return Container(
      padding: EdgeInsets.symmetric(horizontal: 20.wMin),
      child: Row(
        children: [
          Text.rich(TextSpan(
            style: TextStyle(
              fontSize: 40.wMin,
              color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
              fontWeight: FontWeight.w600,
            ),
            children: [
              TextSpan(text: widget.wordData?.word??""),
              TextSpan(
                text: wordIpa != null ? "   / ${widget.wordData?.standardData?.contentIpa?.ipa??''} /" : "",
                style: TextStyle(
                  fontSize: 32.wMin,
                  color: QuizPlayConfig.of(context).quizPlayStyle.cTextSecondary,
                  fontWeight: FontWeight.w400,
                  fontFamily: QuizPlayConfig.of(context).quizPlayStyle.fontPhonetic,
                ),
              ),
            ],
          )),
          Container(
            margin: EdgeInsets.only(left: 10.wMin),
            child: TapScaleWidget(
              onTap: () {
                playWordAudio();
              },
              testId: '${widget.testType}_word_chip',
              testLabel: widget.wordData?.word ?? "",
              scale: 1.03,
              child: Container(
                color: Colors.transparent,
                child: Image.asset(
                  "assets/images/icon_audio_blue.png",
                  width: 60.wMin,
                  height: 60.wMin,
                  package: "quiz_play",
                ),
              ),
            ),
          ),
          const Spacer(),
          Visibility(
            visible: widget.wordData?.score != null,
            child: Text.rich(TextSpan(
              style: TextStyle(
                fontSize: 40.wMin,
                color: QuizPlayConfig.of(context).quizPlayStyle.cTextPrimary,
                fontWeight: FontWeight.w600,
              ),
              children: [
                TextSpan(text: widget.wordData?.score?.toString()??""),
                TextSpan(
                  text: "分",
                  style: TextStyle(
                    fontSize: 28.wMin,
                    color: QuizPlayConfig.of(context).quizPlayStyle.cTextSecondary,
                    fontWeight: FontWeight.w400,
                  ),
                ),
              ],
            )),
          ),
        ],
      ),
    );
  }

  Widget _buildTableHeaderWidget(){
    return Container(
      decoration: BoxDecoration(
        border: Border(
          bottom: BorderSide(width: 1.wMin, color: QuizPlayConfig.of(context).quizPlayStyle.cBorderSecondary),
        ),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _buildTableHeaderItemWidget("音标样音"),
          _buildTableHeaderItemWidget("实际发音"),
          _buildTableHeaderItemWidget("发音判断"),
          _buildTableHeaderItemWidget("评分结果"),
        ],
      ),
    );
  }

  Widget _buildTableHeaderItemWidget(String title){
    return Expanded(
      child: Container(
        alignment: Alignment.center,
        padding: EdgeInsets.symmetric(vertical: 16.wMin),
        child: Text(
          title,
          style: TextStyle(
            fontSize: 24.wMin,
            color: QuizPlayConfig.of(context).quizPlayStyle.cTextSecondary,
            fontWeight: FontWeight.w500,
          ),
        ),
      ),
    );
  }

  Widget _buildTableBodyItemWidget(SentenceEvaluationResultTableModel data, int index){
    QuizPlayStyle quizPlayStyle = QuizPlayConfig.of(context).quizPlayStyle;
    Color bgColor = quizPlayStyle.cBgQuaternary;
    Color textColor = quizPlayStyle.cTextPrimary;
    if(data.judgment == OralEvaluationResultPronunciationEnum.confuse){
      bgColor = quizPlayStyle.cFeedbackWarningBorder;
      textColor = Colors.white;
    }else if(data.judgment == OralEvaluationResultPronunciationEnum.miss){
      bgColor = quizPlayStyle.cFeedbackErrorBorder;
      textColor = Colors.white;
    }else if(data.judgment == OralEvaluationResultPronunciationEnum.extra){
      bgColor = quizPlayStyle.cFeedbackWarningBorder;
      textColor = Colors.white;
    }else if(data.judgment == OralEvaluationResultPronunciationEnum.correct){
      bgColor = quizPlayStyle.cFeedbackSuccessBorder;
      textColor = Colors.white;
    }

    return Container(
      padding: EdgeInsets.symmetric(vertical: 12.wMin),
      child: Row(
        children: [
          _buildTableBodyItemContainerWidget(data.phonetic??"", index, 0, data, bgColor: quizPlayStyle.cBgQuaternary, textColor: quizPlayStyle.cTextPrimary),
          _buildTableBodyItemContainerWidget(data.actual??"", index, 1, data, bgColor: bgColor, textColor: textColor),
          _buildTableBodyItemTextWidget(data.judgment??"", textColor: bgColor),
          _buildTableBodyItemTextWidget(data.score?.toString()??"", textColor: bgColor),
        ],
      ),
    );
  }

// PronunciationBreakdownResultEnum
  Widget _buildTableBodyItemTextWidget(String value, {Color textColor = Colors.white}){

    return Expanded(
      child: Container(
        alignment: Alignment.center,
        child: Text(
          value,
          style: TextStyle(
            fontSize: 24.wMin,
            color: textColor,
            fontWeight: FontWeight.w400,
          ),
        ),
      ),
    );
  }

  Widget _buildTableBodyItemContainerWidget(
    String value, 
    int columIndex, 
    int rowIndex, 
    SentenceEvaluationResultTableModel data, 
    {
      Color bgColor = Colors.transparent,
      Color textColor = Colors.white,
    }){

    return Expanded(
      child: Container(
        alignment: Alignment.center,
        child: TapScaleWidget(
          onTap: () {
            widget.onTapTableItem?.call(columIndex, rowIndex, data);
          },
          testId: '${widget.testType}_word_chip_${columIndex * 1000 + rowIndex}',
          testLabel: value,
          scale: 1.05,
          child: Container(
            height: 56.wMin,
            width: 100.wMin,
            alignment: Alignment.center,
            constraints: BoxConstraints(
              minWidth: 100.wMin,
            ),
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.wMin),
              color: bgColor,
            ),
            child: Text(
              value,
              style: TextStyle(
                fontSize: 32.wMin,
                color: textColor,
                fontWeight: FontWeight.w400,
                fontFamily: QuizPlayConfig.of(context).quizPlayStyle.fontPhonetic,
              ),
            ),
          ),
        ),
      ),
    );
  }

}
