// 条件导入：根据平台选择不同的初始化实现
export 'platform_init_stub.dart'
    if (dart.library.io) 'platform_init_io.dart';
