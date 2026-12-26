
import 'package:flutter/material.dart';
import 'package:flutter/widgets.dart';
import 'package:quiz_play/quiz_play.dart';

import 'sound_blocks_self.dart';
import 'sound_blocks_syllable.dart';


Map<String, dynamic> test = {
          "uid": 457584,
          "type": "SOUND_BLOCKS",
          "purpose": "MEMORY",
          "contentList": [
            {
              "type": "EN_WORD",
              "uid": 111968,
              "semanticId": 676639
            }
          ],
          "stems": [
            {
              "text": "deforestation",
              "gloss": [
                {
                  "lang": "en",
                  "text": "the removal of trees from forests on a large scale"
                },
                {
                  "lang": "zh",
                  "text": "大规模清除森林中的树木"
                }
              ],
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/5C863E7C530160D55576B2F6B2F1AEAC.mp3?auth_key=1769352185-huftbkp337up-0-594574888c462e9bc5afaf2f762b0406",
              "imageUrl": "https://img.timelywise.cn/knowledge/semantic/F0AA4F08E96C6463C08CA7C3ECD42B2F.webp?auth_key=1769352185-rt0bcpnt4bfk-0-f8b76f300db22d17a70822fceb17c953"
            }
          ],
          "options": [
            {
              "text": "de",
              "altText": "ˌdiː",
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/16507DBD7283BF75F49DBAE9F79CC3B2.mp3?auth_key=1769352185-gf2ukwwza0zk-0-bb059ebbac026d5cec0a504609ae6139",
              "positions": [
                0,
                1
              ]
            },
            {
              "text": "for",
              "altText": "ˌfɔːr",
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/E666F3CA676849441D522D6D0EE744C3.mp3?auth_key=1769352185-teb2zqrzvxsz-0-1259513b84c62c4c981cc0f0c6f688bd",
              "positions": [
                2,
                3,
                4
              ]
            },
            {
              "text": "es",
              "altText": "ɪs",
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/0BDA28C540B384B0E1B9B681C2FC1B4A.mp3?auth_key=1769352185-ndernyknnbqs-0-79e2e5498054fbcb7921006b4d641739",
              "positions": [
                5,
                6
              ]
            },
            {
              "text": "ta",
              "altText": "ˈteɪ",
              "audioUrl": "https://track.timelywise.cn/knowledge/speech/6C5DC614A5F73FB59951684E376F5ED6.mp3?auth_key=1769352185-hjys1bmxr668-0-9f518163adcd9c1287d31362d7e1dfcd",
              "positions": [
                7,
                8
              ]
            },
            {
              "text": "tion",
              "altText": "ʃn",
              "audioUrl": "https://track.timelywise.cn/img/V25ZfsU0f5DL9qJg3dYFPP01jH63wL2puZ5gQDm11Mf5wkhK.mp3?auth_key=1769352185-peqb9dnk38wp-0-7e466fcf0f4521466094f5187bed455c",
              "positions": [
                9,
                10,
                11,
                12
              ]
            }
          ],
          "config": {
            "uid": 1473,
            "stemDisplay": "IMAGE",
            "optionDisplay": "TEXT",
            "preTeaching": null,
            "stemAudio": true,
            "optionAudio": true,
            "questionAudio": null,
            "inputMode": "CHOICE",
            "highlight": null,
            "followSentence": null,
            "breakdownLevel": "SYLLABLE",
            "optionCount": null,
            "errorCount": null
          },
          "guide": [
            {
              "lang": "en",
              "text": "Listen to the word, then tap and arrange the sound blocks to spell it correctly. Tap each block to hear its sound."
            },
            {
              "lang": "zh",
              "text": "听单词发音，然后点击并排列声音积木块来正确拼出单词。点击每个积木块可听其发音。"
            }
          ],
          "estimatedTime": 15,
          "status": "UNLEARNED",
          "duration": 0
        };


class SoundBlocks extends StatefulWidget {
  final QuizModel? data;
  final QuizPlayListener? listener;
  /// 拼读积木
  const SoundBlocks({super.key, this.data, this.listener});

  @override
  State<SoundBlocks> createState() => _SoundBlocksState();
}

class _SoundBlocksState extends State<SoundBlocks> {


  @override
  Widget build(BuildContext context) {
    // widget.data = QuizModel.fromJson(test);
    if(widget.data == null) return Container();
    if(widget.data?.config?.breakdownLevel == "PHONEME"){ /// 音素
      return SoundBlocksSelf(data: widget.data, listener: widget.listener);
    }else{
      return SoundBlocksSyllable(data: widget.data, listener: widget.listener);
    }
  }
  

}