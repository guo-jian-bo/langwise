import 'dart:async';

import 'package:flutter/foundation.dart';

class Task {
  final Future<void> Function() job;
  final dynamic completer;
  final String name;
  final int priority;

  Task({
    required this.job,
    required this.completer,
    required this.name,
    this.priority = 0,
  });
}

class QueueUtil {
  final List<Task> _taskQueue = [];
  bool _isProcessing = false;

  // 将任务添加到队列中并按优先级排序
  Future<void> addTask(Task task, {bool isNeedSort = false}) {
    final completer = Completer<void>();

    // 包装任务，并添加到队列中
    _taskQueue.add(Task(
      job: () async {
        try {
          await task.job(); // 执行传入的任务
          completer.complete(); // 标记任务完成
        } catch (e) {
          completer.completeError(e); // 处理错误
        }
      },
      completer: completer,
      name: task.name,
      priority: task.priority,
    ));

    if (isNeedSort) {
      // 按优先级降序排列，优先级数值高的任务排在前面
      _taskQueue.sort((a, b) => b.priority.compareTo(a.priority));
    }

    // 按顺序处理任务队列
    _processQueue();

    return completer.future;
  }

  // 如果没有在处理其他任务，则启动任务处理
  void _processQueue() async {
    if (_isProcessing) return;
    if (_taskQueue.isEmpty) return;

    _isProcessing = true;

    while (_taskQueue.isNotEmpty) {
      final task = _taskQueue.removeAt(0); // 移除并获取优先级最高的任务
      debugPrint("Executing task: ${task.name} with priority ${task.priority}");
      await task.job(); // 执行任务
    }

    _isProcessing = false;
  }

  // 清空任务
  void cancelAllJobs() {
    _taskQueue.clear();
  }
}

/*
使用
void main() async {
  final taskQueue = QueueUtil();

  // 添加任务，指定不同的优先级
  await taskQueue.addTask(Task(
    job: () async {
      await Future.delayed(Duration(seconds: 1));
      print("Task 1 completed");
    },
    name: "Task 1",
    priority: 1,
  ));

  await taskQueue.addTask(Task(
    job: () async {
      await Future.delayed(Duration(seconds: 2));
      print("Task 2 completed");
    },
    name: "Task 2",
    priority: 3, // 更高优先级
  ));

  await taskQueue.addTask(Task(
    job: () async {
      await Future.delayed(Duration(seconds: 1));
      print("Task 3 completed");
    },
    name: "Task 3",
    priority: 2,
  ));

  print("All tasks added to the queue");
}
*/
