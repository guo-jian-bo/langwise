

import 'package:auto_size_text/auto_size_text.dart';
import 'package:flutter/material.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:ui_essentials/ui_essentials.dart';

import '../component/play_icon_button.dart';
import '../models/quiz_play_style.dart';
import '../utils/config.dart';
import '../utils/oral_evaluation_utils.dart';

class PronunciationBreakdownResultTableModel{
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

  PronunciationBreakdownResultTableModel({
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

class PronunciationBreakdownResultWidget extends StatefulWidget {
  /// 总分
  final int totalScore;
  /// 回放录音的回调
  final Future<void> Function()? onPlayAudio;
  /// 点击表格单元的回调
  final void Function(int colum, int row, PronunciationBreakdownResultTableModel data)? onTapTableItem;
  /// 表格列表
  final List<PronunciationBreakdownResultTableModel> tableList;
  /// 题型测试前缀。
  final String? testType;

  const PronunciationBreakdownResultWidget({
    super.key, 

    required this.totalScore,
    this.onPlayAudio,
    this.onTapTableItem,
    required this.tableList,
    this.testType,
  });

  @override
  State<PronunciationBreakdownResultWidget> createState() => _PronunciationBreakdownResultWidgetState();
}

class _PronunciationBreakdownResultWidgetState extends State<PronunciationBreakdownResultWidget> {

  bool isPlaying = false;

  /// 回放录音
  Future<void> _playAudio() async{
    isPlaying = true;
    if(mounted) setState(() {});
    await widget.onPlayAudio?.call();
    isPlaying = false;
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
          SizedBox(height: 32.wMin),
          Expanded(
            child: _buildBodyTableWidget(),
          ),
        ],
      ),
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
    if(widget.tableList.isEmpty) return Container();
    
    return Container(
      width: double.infinity,
      padding: EdgeInsets.only(top: 12.wMin),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.vertical(top: Radius.circular(12.wMin)),
        color: QuizPlayConfig.of(context).quizPlayStyle.cBgTertiary,
      ),
      child: Column(
        children: [
          _buildTableHeaderWidget(),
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

  Widget _buildTableBodyItemWidget(PronunciationBreakdownResultTableModel data, int index){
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
        spacing: 16.wMin,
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
    PronunciationBreakdownResultTableModel data, 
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
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(8.wMin),
              color: bgColor,
            ),
            child: AutoSizeText(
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
