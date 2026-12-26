enum DeviceType {
  ios("IOS", "苹果设备"),
  android("ANDROID", "安卓设备"),
  macOS('MACOS', '苹果电脑'),
  windows('WINDOWS', 'windows电脑'),
  linux('LINUX', 'linux设备'),
  web('WEB', 'linux设备'),
  fuchsia("FUCHSIA", 'Fuchsia设备'),
  other('OTHER', '其他设备');



  final String category;
  final String desc;
  const DeviceType(this.category, this.desc);
  static String getDeviceModelName(String cate) {
    var name = "其他设备";
    for (var item in DeviceType.values) {
      if (item.category.toLowerCase() == cate.toLowerCase()) {
        name = item.desc;
        break;
      }
    }
    return name;
  }
}

