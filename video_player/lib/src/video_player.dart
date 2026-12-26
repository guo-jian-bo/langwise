import 'package:media_kit/media_kit.dart';

abstract class VideoPlayer {

  static void ensureInitialized({String? libmpv}){
    MediaKit.ensureInitialized(libmpv: libmpv);
  }

}