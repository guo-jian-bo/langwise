import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:quiz_play/component/tap_scale_widget.dart';
import 'package:quiz_play/models/vti_vti_selector_model.dart';

class VtiVtiSelectorStemWidget extends StatefulWidget {
  final String? stemText;
  final String? stemTextAudio;
  final String? stemAudio;

  final String? stemImage;
  /// 题干Widget 如果题干内容为空 则不显示
  const VtiVtiSelectorStemWidget({super.key, this.stemText, this.stemAudio, this.stemImage, this.stemTextAudio});

  @override
  State<VtiVtiSelectorStemWidget> createState() => _VtiVtiSelectorStemWidgetState();
}

class _VtiVtiSelectorStemWidgetState extends State<VtiVtiSelectorStemWidget> {
  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Container(
        padding: EdgeInsets.all(10.spMin),
        decoration: BoxDecoration(
          color: const Color(0xffE7EEF3),
          borderRadius: BorderRadius.circular(10),
        ),
        child: Stack(
          children: [
            Column(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                SizedBox(
                  height: !(widget.stemAudio == null || widget.stemAudio == "") ? 60.spMin : 0,
                ),
            
                Visibility(
                  visible: !(widget.stemText == null || widget.stemText == ""),
                  child: Expanded(
                    flex: !(widget.stemImage == null || widget.stemImage == "") ? 2 : 10,
                    child: Container(
                      alignment: Alignment.center,
                      child: SingleChildScrollView(
                        child: Text(
                          widget.stemText??"",
                          style: TextStyle(
                            fontSize: 20.spMin,
                            color: const Color(0xff495166),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
            
                Visibility(
                  visible: !(widget.stemImage == null || widget.stemImage == ""),
                  child: Expanded(
                    flex: 8,
                    child: Container(
                      padding: EdgeInsets.all(10.spMin),
                      child: Image.network(
                        widget.stemImage??"",
                        fit: BoxFit.contain,
                      ),
                    ),
                  ),
                ),

                SizedBox(
                  height: !(widget.stemTextAudio == null || widget.stemTextAudio == "") ? 40.spMin : 0,
                ),

              ],
            ),
            Positioned(
              child: Visibility(
                visible: !(widget.stemAudio == null || widget.stemAudio == ""),
                child: GestureDetector(
                  child: Container(
                    height: 50.spMin,
                    padding: EdgeInsets.symmetric(horizontal: 10.spMin),
                    decoration: BoxDecoration(
                      borderRadius: BorderRadius.circular(10),
                      color: Colors.white,
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 35.spMin,
                          height: 35.spMin,
                          alignment: Alignment.center,
                          decoration: const BoxDecoration(
                            shape: BoxShape.circle,
                            color: Color(0xffEED321),
                          ),
                          child: Icon(Icons.play_arrow, color: Colors.white, size: 22.spMin),
                        ),
                        SizedBox(width: 16.spMin),
                        Expanded(
                          child: Text(
                            "听录音选答案",
                            style: TextStyle(
                              fontSize: 20.spMin,
                              color: const Color(0xff495166),
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
            Positioned(
              right: 0,
              bottom: 0,
              child: Visibility(
                visible: !(widget.stemTextAudio == null || widget.stemTextAudio == ""),
                child: Container(
                  alignment: Alignment.centerRight,
                  child: Container(
                    width: 35.spMin,
                    height: 35.spMin,
                    alignment: Alignment.center,
                    decoration: const BoxDecoration(
                      shape: BoxShape.circle,
                      color: Color(0xff8F73FF),
                    ),
                    child: const Icon(Icons.play_arrow, color: Colors.white),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}


class VtiVtiSelectorOptionWidget extends StatefulWidget {
  final List<VtiVtiSelectorOneOptionData> options;
  /// 0=列表模式，1=网格模式
  final int style;
  final int selectedIndex;
  final int answerNumber;
  final bool showCorrectAnswer;
  /// 题型测试前缀。
  final String? testType;
  final void Function(int index)? onTap;
  const VtiVtiSelectorOptionWidget({super.key, required this.options, this.style = 0, required this.selectedIndex, this.onTap, required this.answerNumber, required this.showCorrectAnswer, this.testType});

  @override
  State<VtiVtiSelectorOptionWidget> createState() => _VtiVtiSelectorOptionWidgetState();
}

class _VtiVtiSelectorOptionWidgetState extends State<VtiVtiSelectorOptionWidget> {
  final String letter = "abcdefghijklmnopqrstuvwxyz";

  @override
  Widget build(BuildContext context) {

    Widget answerIconWidget(VtiVtiSelectorOneOptionData data, int index, {double wh = 35}){
      return Visibility(
        visible: widget.selectedIndex != -1 && (widget.selectedIndex == index || index == widget.answerNumber),
        child: Visibility(
          visible: !widget.showCorrectAnswer && widget.selectedIndex == index,
          child: Container(
            width: wh.spMin,
            height: wh.spMin,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: data.number == widget.answerNumber ? Colors.green : Colors.red,
            ),
            child: Icon(
              data.number == widget.answerNumber ? Icons.check : Icons.clear,
              color: Colors.white,
            ),
          ),
        ),
      );
    }

    Widget optionTextItemWidget(VtiVtiSelectorOneOptionData data, int index){
      String number = "";
      if(index < letter.length && widget.options.length < letter.length) number = "${letter[index]}. ";
      Color color = Colors.white;
      Color borderColor = Colors.white;
      if(index != widget.selectedIndex){
        color = const Color(0xffE7EEF3);
        borderColor = const Color(0xffE7EEF3);
      }else{
        color = index == widget.answerNumber ? const Color(0xffF3FFEB) : const Color(0xffFFF0EC);
        borderColor = index == widget.answerNumber ? const Color(0xff4DD68b) : const Color(0xffFF8585);
      }
      return TapScaleWidget(
        onTap: () => widget.onTap?.call(index),
        testId: '${widget.testType}_option_${index}',
        testLabel: data.optionText ?? "",
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: 10.spMin),
          constraints: BoxConstraints(
            minHeight: 64.spMin,
          ),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              width: 2.spMin,
              color: borderColor,
            ),
          ),
          child: Stack(
            alignment: Alignment.center,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
        
                  Expanded(
                    child: Text(
                      "$number${data.optionText??"......"}",
                      style: TextStyle(
                        fontSize: 20.spMin,
                        color: const Color(0xff495166),
                      ),
                    ),
                  ),
        
                  SizedBox(
                    height: !(data.optionAudio == null || data.optionAudio == "") ? 40.spMin : 0,
                  ),
                ],
              ),
              Positioned(
                right: 0,
                child: Visibility(
                  visible: !(data.optionAudio == null || data.optionAudio == ""),
                  child: Container(
                    alignment: Alignment.centerRight,
                    child: Container(
                      width: 35.spMin,
                      height: 35.spMin,
                      alignment: Alignment.center,
                      decoration: const BoxDecoration(
                        shape: BoxShape.circle,
                        color: Color(0xff8F73FF),
                      ),
                      child: const Icon(Icons.play_arrow, color: Colors.white),
                    ),
                  ),
                ),
              ),
              Positioned(
                right: 0,
                child: answerIconWidget(data, index),
              ),
            ],
          ),
        ),
      );
    }

    Widget optionImageItemWidget(VtiVtiSelectorOneOptionData data, int index){
      String number = "";
      if(index < letter.length && widget.options.length < letter.length) number = "${letter[index]}. ";
      Color color = Colors.white;
      Color borderColor = Colors.white;
      if(index != widget.selectedIndex){
        color = const Color(0xffE7EEF3);
        borderColor = const Color(0xffE7EEF3);
      }else{
        color = index == widget.answerNumber ? const Color(0xffF3FFEB) : const Color(0xffFFF0EC);
        borderColor = index == widget.answerNumber ? const Color(0xff4DD68b) : const Color(0xffFF8585);
      }

      return TapScaleWidget(
        onTap: () => widget.onTap?.call(index),
        testId: '${widget.testType}_option_${index}',
        testLabel: data.optionText ?? "",
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: EdgeInsets.symmetric(horizontal: 5.spMin),
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(10),
            border: Border.all(
              width: 2.spMin,
              color: borderColor,
            ),
          ),
          child: Stack(
            children: [
              Column(
                children: [
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        number,
                        style: TextStyle(
                          fontSize: 24.spMin,
                          color: const Color(0xff495166),
                        ),
                      ),
                      Visibility(
                        visible: !(data.optionAudio == null || data.optionAudio == ""),
                        child: Container(
                          alignment: Alignment.centerRight,
                          child: Container(
                            width: 25.spMin,
                            height: 25.spMin,
                            alignment: Alignment.center,
                            decoration: const BoxDecoration(
                              shape: BoxShape.circle,
                              color: Color(0xff8F73FF),
                            ),
                            child: const Icon(Icons.play_arrow, color: Colors.white),
                          ),
                        ),
                      ),
                    ],
                  ),
                  Expanded(
                    child: Image.network(
                      data.optionImage??"",
                      fit: BoxFit.contain,
                    ),
                  ),
                ],
              ),
              Positioned(
                bottom: 5.spMin,
                right: 5.spMin,
                child: answerIconWidget(data, index, wh: 25.spMin),
              ),
            ],
          ),
        ),
      );
    }

    if(widget.style == 0){
      return Expanded(
        child: ListView.separated(
          itemCount: widget.options.length,
          padding: EdgeInsets.zero,
          separatorBuilder: (context, index) => SizedBox(height: 10.spMin),
          itemBuilder: (context, index) {
            return optionTextItemWidget(widget.options[index], index);
          },
        ),
      );
    }else if(widget.style == 1){
      return Expanded(
        child: GridView.builder(
          itemCount: widget.options.length,
          clipBehavior: Clip.none,
          padding: EdgeInsets.zero,
          gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
            crossAxisCount: 2,
            crossAxisSpacing: 10.spMin,
            mainAxisSpacing: 10.spMin,
          ),
          itemBuilder: (context, index) {
            return optionImageItemWidget(widget.options[index], index);
          },
        ),
      );
    }

    return Container();

    
  }
}
