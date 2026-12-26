

import 'words_utils.dart';

final Map<WSOrientationOwn, WSOrientationFnOwn> wsSkipOrientations = {
  WSOrientationOwn.horizontal: (int x, int y, int l) {
    return WSPositionOwn(x: 0, y: y + 1);
  },
  WSOrientationOwn.horizontalBack: (int x, int y, int l) {
    return WSPositionOwn(x: l - 1, y: y);
  },
  WSOrientationOwn.vertical: (int x, int y, int l) {
    return WSPositionOwn(x: 0, y: y + 100);
  },
  WSOrientationOwn.verticalUp: (int x, int y, int l) {
    return WSPositionOwn(x: 0, y: l - 1);
  },
  WSOrientationOwn.diagonal: (int x, int y, int l) {
    return WSPositionOwn(x: 0, y: y + 1);
  },
  WSOrientationOwn.diagonalBack: (int x, int y, int l) {
    return WSPositionOwn(x: l - 1, y: x >= l - 1 ? y + 1 : y);
  },
  WSOrientationOwn.diagonalUp: (int x, int y, int l) {
    return WSPositionOwn(x: 0, y: y < l - 1 ? l - 1 : y + 1);
  },
  WSOrientationOwn.diagonalUpBack: (int x, int y, int l) {
    return WSPositionOwn(x: l - 1, y: x >= l - 1 ? y + 1 : y);
  }
};
