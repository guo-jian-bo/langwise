import 'package:ui_essentials/src/widgets/screen_utils.dart';

extension NumExtension on num {
  // 适配后的宽/最小尺寸为准
  double get wMin => ScreenUtils().getMinScaledWidth(this);

  // 适配后的宽/最大尺寸为准
  double get wMax => ScreenUtils().getMaxScaledWidth(this);

  // 适配后的高
  double get wh => ScreenUtils().getScaledHeight(this);

  // 适配后的宽
  double get ww => ScreenUtils().getScaledWidth(this);

  // 适配后的圆角
  double radius(num r) => r * ScreenUtils().minScale;
}
