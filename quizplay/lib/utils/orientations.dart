

import 'words_utils.dart';

final Map<WSOrientationOwn, WSOrientationFnOwn> wsOrientations = {
  WSOrientationOwn.horizontal: (int x, int y, int i) {
    return WSPositionOwn(x: x + i, y: y);
  },
  WSOrientationOwn.horizontalBack: (int x, int y, int i) {
    return WSPositionOwn(x: x - i, y: y);
  },
  WSOrientationOwn.vertical: (int x, int y, int i) {
    return WSPositionOwn(x: x, y: y + i);
  },
  WSOrientationOwn.verticalUp: (int x, int y, int i) {
    return WSPositionOwn(x: x, y: y - i);
  },
  WSOrientationOwn.diagonal: (int x, int y, int i) {
    return WSPositionOwn(x: x + i, y: y + i);
  },
  WSOrientationOwn.diagonalBack: (int x, int y, int i) {
    return WSPositionOwn(x: x - i, y: y + i);
  },
  WSOrientationOwn.diagonalUp: (int x, int y, int i) {
    return WSPositionOwn(x: x + i, y: y - i);
  },
  WSOrientationOwn.diagonalUpBack: (int x, int y, int i) {
    return WSPositionOwn(x: x - i, y: y - i);
  }
};
