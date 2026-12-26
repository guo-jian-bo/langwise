import '../models/quiz_play_model.dart';

class DataUtils{

  static List<QuizPlayModelOptions> getOptions(QuizPlayModelStems? stem, QuizPlayModel? data){
    List<QuizPlayModelOptions> optionsResp = [];
    if(data == null || stem == null) return optionsResp;
    List<QuizPlayModelStems?>? stems = data.stems;
    if(stems == null) return optionsResp;
    List<QuizPlayModelOptions?>? optionsData = data.options;
    if(optionsData == null) return optionsResp;
    for(int i = 0; i < optionsData.length; i++){
      if(optionsData[i] == null) continue;
      if(stem.stemIndex == optionsData[i]!.steamIndex){
        optionsResp.add(optionsData[i]!);
      }
    }
    return optionsResp;
  }

}