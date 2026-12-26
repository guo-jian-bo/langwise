
import 'dart:developer';

class DateFormatUtil {

  /// 获取本周日期
  static List<DateTime> getCurrentWeekDates() {
    DateTime today = DateTime.now();
    // 找到本周的周日（假设周日是一周的第一天）
    DateTime sunday = today.subtract(Duration(days: today.weekday % 7));
    
    List<DateTime> weekDates = [];
    for (int i = 0; i < 7; i++) {
      weekDates.add(sunday.add(Duration(days: i)));
    }
    
    return weekDates;
  }

  /// 将毫秒转换为分秒
  static String convertMillisecondsToMinSec(int milliseconds) {
    int seconds = milliseconds ~/ 1000;  // 用整除得到秒数
    return convertSecondsToMinSec(seconds);
  }

  /// 将妙转换为分秒
  static String convertSecondsToMinSec(int seconds) {
    int minutes = seconds ~/ 60;  // 用整除得到分钟数
    int remainingSeconds = seconds % 60;  // 得到剩余的秒数
    
    // 使用字符串格式化，确保分钟和秒数为两位数
    return '${minutes.toString().padLeft(2, '0')}:${remainingSeconds.toString().padLeft(2, '0')}';
  }

  ///2024-07-09 格式转 7月19号
  static String date2day(String date) {
    try {
      final arrays = date.split('-');
      return '${int.parse(arrays[1])}月${int.parse(arrays[2])}号';
    } catch (e) {
      log("date2day error = $e");
    }

    return date;
  }


  static String combineHourMinute(Duration duration) {
    String twoDigits(int n) => n.toString().padLeft(2, '0');
    final hours = twoDigits(duration.inHours);
    final minutes = twoDigits(duration.inMinutes.remainder(60));
    return '$hours:$minutes';
  }


  /// 判断日期，是今日还是昨日
  /// 返回值：0今日，-1昨日，1未来
  static int getTodayState(String? date, {Duration offset = Duration.zero}) {
    if (date == null || date.isEmpty) {
      return -1;
    }
    DateTime dateTime = DateTime.parse(date);

    DateTime today = DateTime.now();

    // 获取今天的 0 点时间
    DateTime todayZero = DateTime(today.year, today.month, today.day).toUtc();

    todayZero = todayZero.add(offset);

    // NLogger.d('$TAG 当前UTC时间 -> ${todayZero} dateTime -> $dateTime');

    if (dateTime.year == todayZero.year && dateTime.month == todayZero.month && dateTime.day == todayZero.day) {
      // debugPrint('这个日期是今天');
      // NLogger.d('$TAG date 000 -> ${date}');
      return 0;
    } else if (dateTime.isBefore(today)) {
      // NLogger.d('$TAG date -1-1-1 -> ${date}');
      return -1;
    } else {
      // NLogger.d('$TAG date 111 -> ${date}');
      return 1;
    }
  }

  static bool isDateAfterToday(DateTime date) {
    DateTime today = DateTime.now();
    today = DateTime(today.year, today.month, today.day);
    return date.isAfter(today);
  }

  /// 获取北京时间
  static String getBeijingTime() {
    // 获取当前时间的UTC时间
    DateTime now = DateTime.now().toUtc();
    // 创建一个UTC+8的时区偏移 要获取北京时间 东八区  所以是偏移 8
    Duration offset = const Duration(hours: 8);

    DateTime nowInUtc = now.add(offset);
    return nowInUtc.toString();
  }

  /// 把时间转为utc时间
  static DateTime toUtcTime(DateTime date) {
    return date.toUtc();
  }

  static bool isTimeInRange(Duration time, Duration start, Duration end) {
    // 确保 start <= end
    if (start > end) {
      throw ArgumentError('Start time must be less than or equal to end time.');
    }
    return time >= start && time <= end;
  }

  static bool isTodayWeekend() {
    // 获取当前日期
    DateTime now = DateTime.now();

    // 获取今天是星期几
    int weekday = now.weekday; // 1 = Monday, 7 = Sunday

    // 判断是否为周末（星期六或星期日）
    return weekday == DateTime.saturday || weekday == DateTime.sunday;
  }

  static bool isTimestampToday(int timestamp) {
    // 将时间戳转换为 DateTime 对象
    DateTime dateTime = DateTime.fromMillisecondsSinceEpoch(timestamp);

    // 获取当前日期
    DateTime now = DateTime.now();

    // 比较日期的年、月、日
    return dateTime.year == now.year && dateTime.month == now.month && dateTime.day == now.day;
  }

  static bool isToday(DateTime? date1, DateTime? date2){
    if(date1 == null && date2 == null) return false;
    return date1?.year == date2?.year && date1?.month == date2?.month && date1?.day == date2?.day;
  }

  /// 周数组
  static List<String> getWeekList(){
    return [
      "周一",
      "周二",
      "周三",
      "周四",
      "周五",
      "周六",
      "周日",
    ];
  }

  /// 周数组
  static List<String> getWeekList1(){
    return [
      "一",
      "二",
      "三",
      "四",
      "五",
      "六",
      "日",
    ];
  }

  /// 根据周int获取周字符串
  static String getWeekStrForInt(int weekDay){
    return getWeekList()[weekDay - 1];
  }

}

extension StringExtension on String? {
  bool equalsIgnoreCase(String? other) {
    if (this == null && other == null) {
      return true;
    } else if (this != null && other != null) {
      return this!.toLowerCase() == other.toLowerCase();
    }
    return false;
  }
}

extension IntExt on int? {
  String padLeft(int width, String padding) {
    if (this == null) return '';
    return toString().padLeft(width, padding);
  }
}
