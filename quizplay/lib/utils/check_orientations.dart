

import 'words_utils.dart';

final Map<WSOrientationOwn, WSCheckOrientationFnOwn> wsCheckOrientations = {
  WSOrientationOwn.horizontal: (int x, int y, int h, int w, int l) {
    return w >= x + l;
  },
  WSOrientationOwn.horizontalBack: (int x, int y, int h, int w, int l) {
    return x + 1 >= l;
  },
  WSOrientationOwn.vertical: (int x, int y, int h, int w, int l) {
    return h >= y + l;
  },
  WSOrientationOwn.verticalUp: (int x, int y, int h, int w, int l) {
    return y + 1 >= l;
  },
  WSOrientationOwn.diagonal: (int x, int y, int h, int w, int l) {
    return w >= x + l && h >= y + l;
  },
  WSOrientationOwn.diagonalBack: (int x, int y, int h, int w, int l) {
    return x + 1 >= l && h >= y + l;
  },
  WSOrientationOwn.diagonalUp: (int x, int y, int h, int w, int l) {
    return w >= x + l && y + 1 >= l;
  },
  WSOrientationOwn.diagonalUpBack: (int x, int y, int h, int w, int l) {
    return x + 1 >= l && y + 1 >= l;
  },
};
