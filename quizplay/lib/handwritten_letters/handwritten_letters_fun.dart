import 'dart:math';

import 'package:flutter/material.dart';
import 'package:ui_essentials/ui_essentials.dart';

class HandwrittenLettersFun{


  /// 用户绘画路径消失的过渡 （透明动画）
  static void animToDisappear(that, {void Function(double)? onUpdate, void Function()? onCompleted, int milliseconds = 200}){
     final AnimationController matchController = AnimationController(
      vsync: that,
      duration: Duration(milliseconds: milliseconds), // 动画时长
    );

    final Animation<double> animation = Tween<double>(
      begin: 1.0,
      end: 0.0,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeInOut, // 更平滑的曲线
    ));

    matchController.addListener(() {
      onUpdate?.call(animation.value);
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    // 开启动画
    matchController.forward();
  }

  /// 从用户绘画路径过渡到标准路径
  static Future<void> animToStandard(List<Offset> begin, List<Offset> end, that, {void Function(Path)? onUpdate, void Function()? onCompleted}) async{ 
    final AnimationController matchController = AnimationController(
      vsync: that,
      duration: const Duration(milliseconds: 300), // 动画时长
    );

    final Animation<List<Offset>> animation = _OffsetListTween(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.easeInOut, // 更平滑的曲线
    ));

    matchController.addListener(() {
      onUpdate?.call(offsetToPath(animation.value));
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    // 开启动画
    matchController.forward();
  }

  static Path offsetToPath(List<Offset> list){
    Path resultPath = Path();
    for (int i = 0; i < list.length; i++) {
      if (i == 0) {
        resultPath.moveTo(list[i].dx, list[i].dy);
      } else {
        resultPath.lineTo(list[i].dx, list[i].dy);
      }
    }
    return resultPath;
  }

  static Future<void> animToComplete(Offset begin, Offset end, that, {void Function(Offset, double)? onUpdate, void Function()? onCompleted}) async{
    final AnimationController matchController = AnimationController(
      vsync: that,
      duration: const Duration(milliseconds: 300), // 动画时长
    );

    final Animation<Offset> animation = Tween<Offset>(
      begin: begin,
      end: end,
    ).animate(CurvedAnimation(
      parent: matchController,
      curve: Curves.linear, // 更平滑的曲线
    ));

    matchController.addListener(() {
      onUpdate?.call(animation.value, matchController.value);
    });

    matchController.addStatusListener((status) {
      if (status == AnimationStatus.completed) {
        matchController.dispose();
        onCompleted?.call();
      }
    });
    // 开启动画
    matchController.forward();
  }

  // 计算路径长度
  static double calculatePathLength(List<Offset> path) {
    double totalLength = 0.0;
    for (int i = 1; i < path.length; i++) {
      totalLength += (path[i] - path[i - 1]).distance;
    }
    return totalLength;
  }


  /// 计算两点间的欧几里得距离
  static double _distance(Offset a, Offset b) {
    return sqrt(pow(a.dx - b.dx, 2) + pow(a.dy - b.dy, 2));
  }

  /// 计算路径的总长度
  static double _calculatePathLength(List<Offset> path) {
    double length = 0.0;
    for (int i = 1; i < path.length; i++) {
      length += _distance(path[i - 1], path[i]);
    }
    return length;
  }

  /// 对路径进行线性插值，将路径统一为相同的长度
  static List<Offset> _interpolatePath(List<Offset> path, int targetLength) {
    if (path.length == targetLength) {
      return path;
    }

    List<Offset> interpolatedPath = [];
    double step = (path.length - 1) / (targetLength - 1);

    for (int i = 0; i < targetLength; i++) {
      double t = i * step;
      int index = t.toInt();
      double fraction = t - index;

      if (index + 1 < path.length) {
        // 线性插值
        double x = path[index].dx + fraction * (path[index + 1].dx - path[index].dx);
        double y = path[index].dy + fraction * (path[index + 1].dy - path[index].dy);
        interpolatedPath.add(Offset(x, y));
      } else {
        // 处理最后一个点
        interpolatedPath.add(path[index]);
      }
    }

    return interpolatedPath;
  }

  static double _totalTurningAngle(List<Offset> path) {
    if (path.length < 3) return 0.0;
    List<double> angles = [];
    for (int i = 1; i < path.length; i++) {
      final Offset v = path[i] - path[i - 1];
      angles.add(atan2(v.dy, v.dx));
    }
    double sum = 0.0;
    for (int i = 1; i < angles.length; i++) {
      sum += _normalizeAngle(angles[i] - angles[i - 1]);
    }
    return sum;
  }

  static double _normalizeAngle(double angle) {
    return atan2(sin(angle), cos(angle));
  }

  /// 计算两条路径的方向相似度
  static double calculateDirectionSimilarity(List<Offset> userPath, List<Offset> referencePath) {
    if (userPath.isEmpty || referencePath.isEmpty) {
      return 0.0;
    }

    double directionSimilarity = 0.0;
    int validVectors = 0;
    
    for (int i = 1; i < userPath.length; i++) {
      Offset userVector = userPath[i] - userPath[i - 1];
      Offset refVector = referencePath[i] - referencePath[i - 1];
      
      // 计算向量长度
      double userVectorLength = sqrt(userVector.dx * userVector.dx + userVector.dy * userVector.dy);
      double refVectorLength = sqrt(refVector.dx * refVector.dx + refVector.dy * refVector.dy);
      
      // 避免除以零
      if (userVectorLength > 0.001 && refVectorLength > 0.001) {
        // 计算归一化向量的点积（余弦相似度）
        double dotProduct = (userVector.dx * refVector.dx + userVector.dy * refVector.dy) / 
                           (userVectorLength * refVectorLength);
        directionSimilarity += dotProduct;
        validVectors++;
      }
    }
    
    // 计算平均方向相似度
    double avgDirectionSimilarity = validVectors > 0 ? directionSimilarity / validVectors : 0;
    return avgDirectionSimilarity;
  }



  /// 计算两条路径的相似度
  /// 返回相似度 0 - 100
  static double calculateSimilarity(List<Offset> userPath, List<Offset> referencePath) {
    if (userPath.isEmpty || referencePath.isEmpty) {
      return 0;
    }

    // 长度相对误差容忍阈值（比例）：0.8 表示用户路径长度与参考长度允许最多 80% 的偏差
    double lengthError = 0.7;
    // 起点/终点误差容忍度的比例：按参考路径总长度的百分比计算容忍距离，避免线越长越严格
    double startEndToleranceRatio = 0.4;
    // 起点/终点误差容忍度的实际数值：运行时由 referencePathLength * startEndToleranceRatio 得出
    double startEndTolerance = 0;
    // 路径中间段的平均点距误差容忍比例：用于计算允许的平均距离（maxAllowedError = referencePathLength * cneterError）
    double cneterError = 0.4;
    // 方向相似度阈值：基于向量余弦相似度，达到该阈值才给方向分
    double directionThreshold = 0.1;

    double totalScore = 0.0;

    double userPathLength = _calculatePathLength(userPath);
    double referencePathLength = _calculatePathLength(referencePath);
    
    double lengthScore = 0.0;
    if(referencePathLength <= 3){
      // 如果路径长度小于等于3，只比较起点和终点的误差，直接返回分数
      startEndTolerance = 150.wMin;
      double startDistance = _distance(userPath.first, referencePath.first);
      double endDistance = _distance(userPath.last, referencePath.last);
      // print("标准路径长度小于等于3  容忍度=$startEndTolerance  起点实际误差=$startDistance  终点实际误差$endDistance");
      
      double shortPathScore = 0.0;
      // 起点分数 (50分)
      if (startDistance <= startEndTolerance) {
        shortPathScore += 50.0 * (1.0 - startDistance / startEndTolerance);
      }
      // 终点分数 (50分)
      if (endDistance <= startEndTolerance) {
        shortPathScore += 50.0 * (1.0 - endDistance / startEndTolerance);
      }
      
      // 确保分数在0-100范围内
      shortPathScore = shortPathScore.clamp(0.0, 100.0);
      // print("短路径总分数: $shortPathScore");
      
      return shortPathScore;
    }
    
    startEndTolerance = referencePathLength * startEndToleranceRatio;

    double lengthDiffRatio = (userPathLength - referencePathLength).abs() / referencePathLength;
    // print("长度误差： 容忍度=$lengthError  实际误差=$lengthDiffRatio");
    
    // 长度分数：误差越小分数越高
    if (lengthDiffRatio <= lengthError) {
      lengthScore = 25.0 * (1.0 - lengthDiffRatio / lengthError);
    } else {
      lengthScore = 0.0;
    }
    totalScore += lengthScore;

    // 2. 判断起点和终点的误差 (25分)
    double startDistance = _distance(userPath.first, referencePath.first);
    double endDistance = _distance(userPath.last, referencePath.last);
    // print("起终误差  容忍度=$startEndTolerance  起点实际误差=$startDistance  终点实际误差$endDistance");
    
    double startEndScore = 0.0;
    // 起点分数 (12.5分)
    if (startDistance <= startEndTolerance) {
      startEndScore += 12.5 * (1.0 - startDistance / startEndTolerance);
    }
    // 终点分数 (12.5分)
    if (endDistance <= startEndTolerance) {
      startEndScore += 12.5 * (1.0 - endDistance / startEndTolerance);
    }
    totalScore += startEndScore;

    // 3. 对路径进行插值，使其长度一致
    int maxLength = max(userPath.length, referencePath.length);
    List<Offset> normalizedUserPath = _interpolatePath(userPath, maxLength);
    List<Offset> normalizedReferencePath = _interpolatePath(referencePath, maxLength);

    // 方向朝向强约束：若整体转向相反（如顺时针 vs 逆时针），直接判定失败
    double userTurn = _totalTurningAngle(normalizedUserPath);
    double refTurn = _totalTurningAngle(normalizedReferencePath);
    bool orientationMismatch = (userTurn.sign != refTurn.sign) && (userTurn.abs() > pi / 2) && (refTurn.abs() > pi / 2);
    if (orientationMismatch) {
      // print("绘制方向与标准相反，判定失败");
      return 0.0;
    }

    // 平移对齐以降低位置严格度（消除整体偏移）
    Offset translationOffset = _averageOffset(normalizedUserPath, normalizedReferencePath);
    List<Offset> alignedUserPath = normalizedUserPath.map((p) => p - translationOffset).toList();

    double directionSimilarity = calculateDirectionSimilarity(normalizedUserPath, normalizedReferencePath);
    // print("方向相似度: $directionSimilarity (阈值: $directionThreshold)");
    
    double directionScore = 0.0;
    if (directionSimilarity >= directionThreshold) {
      // 方向分数：相似度越高分数越高
      directionScore = 25.0 * (directionSimilarity / 1.0); // 假设最大相似度为1.0
    }
    totalScore += directionScore;

    // 5. 判断路径的中间部分是否相似 (25分)
    double totalDistanceDiff = 0.0;
    for (int i = 0; i < maxLength; i++) {
      totalDistanceDiff += _distance(alignedUserPath[i], normalizedReferencePath[i]);
    }
    double averageDistanceDiff = totalDistanceDiff / maxLength;
    
    // 根据路径长度差异计算允许的最大误差
    double maxAllowedError = referencePathLength * cneterError;
    if(referencePathLength < 250.wMin) maxAllowedError = 50;
    // print(referencePathLength);
    // print("中间曲度误差  容忍度=$maxAllowedError  实际误差$averageDistanceDiff");

    double centerScore = 0.0;
    if (averageDistanceDiff <= maxAllowedError) {
      centerScore = 25.0 * (1.0 - averageDistanceDiff / maxAllowedError);
    }
    totalScore += centerScore;

    // 确保分数在0-100范围内
    totalScore = totalScore.clamp(0.0, 100.0);
    
    // print("总相似度分数: $totalScore (长度:$lengthScore, 起终:$startEndScore, 方向:$directionScore, 曲度:$centerScore)");
    
    // print("总相似度分数: $totalScore");
    return totalScore;
  }

  static Offset _averageOffset(List<Offset> a, List<Offset> b) {
    int n = min(a.length, b.length);
    double dx = 0.0, dy = 0.0;
    for (int i = 0; i < n; i++) {
      dx += a[i].dx - b[i].dx;
      dy += a[i].dy - b[i].dy;
    }
    return Offset(dx / n, dy / n);
}
  
}


class _OffsetListTween extends Tween<List<Offset>> {
  _OffsetListTween({required List<Offset> begin, required List<Offset> end})
      : super(begin: begin, end: end);

  @override
  List<Offset> lerp(double t) {
    // 确保两条路径点数一致
    int maxLength = max(begin!.length, end!.length);
    List<Offset> normalizedBegin = normalizePath(begin!, maxLength);
    List<Offset> normalizedEnd = normalizePath(end!, maxLength);

    // 计算贝塞尔曲线插值
    List<Offset> result = [];
    result.add(Offset.lerp(normalizedBegin.first, normalizedEnd.first, t)!);

    for (int i = 0; i < normalizedBegin.length - 3; i++) {
      result.add(bezierInterpolate(normalizedBegin[i], normalizedBegin[i + 1],
          normalizedEnd[i + 1], normalizedEnd[i + 2], t));
    }
    if (normalizedBegin.length >= 2 && normalizedEnd.length >= 2) {
      result.add(Offset.lerp(normalizedBegin.last, normalizedEnd.last, t)!);
    }
    return result;
  }

  List<Offset> normalizePath(List<Offset> path, int targetLength) {
    if (path.isEmpty) {
      throw ArgumentError("Path cannot be empty.");
    }

    if (path.length == targetLength) {
      return path;  // 长度已经一致，无需处理
    }

    List<Offset> result = List.from(path);

    // 平滑插值：避免硬折线
    if (path.length < targetLength) {
      int currentLength = path.length;
      double step = (currentLength - 1) / (targetLength - 1);  // 计算每个插值步长

      // 通过插值生成目标长度的路径
      result = [];
      for (int i = 0; i < targetLength; i++) {
        double t = i * step;
        int startIndex = t.floor();
        int endIndex = t.ceil();

        if (startIndex == endIndex) {
          result.add(path[startIndex]);
        } else {
          if(endIndex >= path.length) continue;
          // 计算两个点之间的插值
          Offset start = path[startIndex];
          Offset end = path[endIndex];
          double weight = t - startIndex;  // 计算插值权重
          result.add(Offset.lerp(start, end, weight)!);
        }
      }
    } else {
      // 如果路径过长，直接截断
      result = result.sublist(0, targetLength);
    }

    return result;
  }


  // 三次贝塞尔曲线插值
  Offset bezierInterpolate(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
    double x = pow((1 - t), 3) * p0.dx + 3 * pow((1 - t), 2) * t * p1.dx +
        3 * (1 - t) * pow(t, 2) * p2.dx + pow(t, 3) * p3.dx;
    double y = pow((1 - t), 3) * p0.dy + 3 * pow((1 - t), 2) * t * p1.dy +
        3 * (1 - t) * pow(t, 2) * p2.dy + pow(t, 3) * p3.dy;
    return Offset(x, y);
  }

  

}


