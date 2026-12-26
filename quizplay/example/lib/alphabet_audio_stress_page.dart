import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:audio_player_ex/audio_player_ex.dart';
import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:path_provider/path_provider.dart';
import 'package:quiz_play/models/quiz_letters_model.dart';
import 'package:quiz_play/utils/utils.dart';

import 'audio_debug_reporter.dart';
import 'singleton_play_file_or_net.dart';

class AlphabetAudioStressPage extends StatefulWidget {
  const AlphabetAudioStressPage({super.key});

  @override
  State<AlphabetAudioStressPage> createState() => _AlphabetAudioStressPageState();
}

class _AlphabetAudioStressPageState extends State<AlphabetAudioStressPage> with WidgetsBindingObserver {
  static const String _stemAudioUrl = 'https://track.timelywise.cn/knowledge/speech/45FD0F2561ADF940BC97C88F7024AFF5.mp3?auth_key=1785157123-ehtnt4a91pwj-0-c3a77dae12ecaef8f8c8c45eeebf8dd5';

  final Dio _dio = Dio();
  final AudioPlayerEx _stemPlayer = AudioPlayerEx(businessKey: QuizAudioErrorMonitor.instance.businessKey);
  final Random _random = Random();
  final List<String> _targetWord = const ['a', 'p', 'p', 'l', 'e'];
  final List<String> _eventLines = <String>[];
  final bool _showEventFeed = false;

  final Map<String, QuizLettersModel> _letters = <String, QuizLettersModel>{};
  final Map<String, String> _localAudioPaths = <String, String>{};
  StreamSubscription<PlayerState>? _playerStateSub;
  StreamSubscription<Duration>? _playerPositionSub;
  Timer? _autoTimer;
  Timer? _eventFlushTimer;
  bool _eventFlushScheduled = false;
  DateTime _lastUiRefreshAt = DateTime.fromMillisecondsSinceEpoch(0);

  bool _loading = true;
  bool _useAudioContext = false;
  bool _autoStressRunning = false;
  bool _autoStressInfinite = false;
  bool _allowRoundOverlap = false;
  bool _roundRunning = false;
  bool _stemPlaying = false;
  bool _prefetching = false;
  int _autoRounds = 0;
  int _targetAutoRounds = 120;
  int _lettersPerRound = 18;
  int _roundIntervalMs = 900;
  int _letterGapMinMs = 8;
  int _letterGapMaxMs = 20;
  bool _burstEnabled = false;
  int _burstEveryRounds = 0;
  int _burstLetterCount = 0;
  int _burstGapMinMs = 0;
  int _burstGapMaxMs = 0;
  int _stressSession = 0;
  String _status = '等待开始';
  String? _activeTraceId;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    unawaited(_bootstrap());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _autoTimer?.cancel();
    _eventFlushTimer?.cancel();
    _playerStateSub?.cancel();
    _playerPositionSub?.cancel();
    _stemPlayer.dispose();
    unawaited(SingletonPlayFileOrNet.disposePlayer());
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    _pushLocalEvent('生命周期: $state');
    // #region debug-point E:lifecycle
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'E',
      location: 'alphabet_audio_stress_page.dart:lifecycle',
      msg: 'lifecycle changed',
      traceId: _activeTraceId,
      data: <String, dynamic>{'state': state.name, 'autoStressRunning': _autoStressRunning, 'stemPlaying': _stemPlaying},
    ));
    // #endregion
  }

  Future<void> _bootstrap() async {
    _pushLocalEvent('页面初始化');
    // #region debug-point A:page-init
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'A',
      location: 'alphabet_audio_stress_page.dart:bootstrap',
      msg: 'stress page init',
      data: <String, dynamic>{'useAudioContext': _useAudioContext},
    ));
    // #endregion
    _bindStemPlayerStreams();
    await _loadLetterAudios();
    await _prefetchAudioFiles();
  }

  void _bindStemPlayerStreams() {
    _playerStateSub?.cancel();
    _playerPositionSub?.cancel();
    _playerStateSub = _stemPlayer.onPlayerStateChanged.listen((PlayerState state) {
      _pushLocalEvent('题干状态: $state');
      _stemPlaying = state == PlayerState.playing;
      // #region debug-point D:stem-state
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'D',
        location: 'alphabet_audio_stress_page.dart:onPlayerStateChanged',
        msg: 'stem player state changed',
        traceId: _activeTraceId,
        data: <String, dynamic>{'state': state.name, 'autoStressRunning': _autoStressRunning},
      ));
      // #endregion
    });
  }

  Future<void> _loadLetterAudios() async {
    if (mounted) {
      setState(() {
        _loading = true;
        _status = '加载字母音频配置中';
      });
    }
    try {
      final Response<dynamic> response = await _dio.get('http://api-demo.timelywise.cn/accounts/resource/common/config');
      final Map<String, dynamic> jsonResponse = response.data is String ? jsonDecode(response.data as String) as Map<String, dynamic> : response.data as Map<String, dynamic>;
      final List<dynamic> respList = (jsonResponse['data']?['letters'] as List<dynamic>? ?? <dynamic>[]);
      _letters.clear();
      _localAudioPaths.clear();
      for (final dynamic item in respList) {
        final QuizLettersModel model = QuizLettersModel.fromJson(item as Map<String, dynamic>);
        final String key = (model.letter ?? '').toLowerCase();
        if (key.isNotEmpty) {
          _letters[key] = model;
        }
      }
      _pushLocalEvent('字母音频加载完成: ${_letters.length}');
      // #region debug-point A:letters-loaded
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'A',
        location: 'alphabet_audio_stress_page.dart:loadLetterAudios',
        msg: 'letter audio config loaded',
        data: <String, dynamic>{'count': _letters.length, 'keys': _letters.keys.take(8).toList()},
      ));
      // #endregion
    } catch (e) {
      _pushLocalEvent('字母音频加载失败: $e');
      // #region debug-point A:letters-load-failed
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'A',
        location: 'alphabet_audio_stress_page.dart:loadLetterAudios',
        msg: 'letter audio config load failed',
        data: <String, dynamic>{'error': e.toString()},
      ));
      // #endregion
    } finally {
      if (mounted) {
        setState(() {
          _loading = false;
          _status = '准备就绪';
        });
      }
    }
  }

  Future<void> _prefetchAudioFiles() async {
    if (mounted) {
      setState(() {
        _prefetching = true;
        _status = '预下载音频中';
      });
    }
    final Directory tempDir = await getTemporaryDirectory();
    final Directory cacheDir = Directory('${tempDir.path}/quiz_play_audio_stress');
    if (!await cacheDir.exists()) {
      await cacheDir.create(recursive: true);
    }
    int successCount = 0;
    try {
      final String? stemPath = await _downloadAudioToFile(
        key: 'stem',
        url: _stemAudioUrl,
        cacheDir: cacheDir,
      );
      if (stemPath != null) {
        _localAudioPaths['stem'] = stemPath;
        successCount++;
      }
      for (final String letter in _targetWord.toSet()) {
        final QuizLettersModel? model = _letters[letter];
        final String? letterUrl = model?.audioUrl?.trim();
        if (letterUrl == null || letterUrl.isEmpty) continue;
        final String? path = await _downloadAudioToFile(
          key: 'letter-$letter',
          url: letterUrl,
          cacheDir: cacheDir,
        );
        if (path != null) {
          _localAudioPaths['letter-$letter'] = path;
          successCount++;
        }
      }
      _pushLocalEvent('本地音频准备完成: $successCount');
      // #region debug-point A:prefetch-finished
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'A',
        location: 'alphabet_audio_stress_page.dart:prefetchAudioFiles',
        msg: 'audio prefetch finished',
        data: <String, dynamic>{'successCount': successCount, 'localKeys': _localAudioPaths.keys.toList()},
      ));
      // #endregion
    } catch (e) {
      _pushLocalEvent('预下载失败: $e');
      // #region debug-point A:prefetch-failed
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'A',
        location: 'alphabet_audio_stress_page.dart:prefetchAudioFiles',
        msg: 'audio prefetch failed',
        data: <String, dynamic>{'error': e.toString()},
      ));
      // #endregion
    } finally {
      if (mounted) {
        setState(() {
          _prefetching = false;
          _status = '准备就绪';
        });
      }
    }
  }

  Future<String?> _downloadAudioToFile({
    required String key,
    required String url,
    required Directory cacheDir,
  }) async {
    final String safeName = key.replaceAll(RegExp(r'[^a-zA-Z0-9._-]+'), '_');
    final String extension = Uri.tryParse(url)?.pathSegments.isNotEmpty == true ? '.${Uri.parse(url).pathSegments.last.split('.').last}' : '.mp3';
    final File file = File('${cacheDir.path}/$safeName$extension');
    if (await file.exists() && await file.length() > 0) {
      _pushLocalEvent('复用本地音频: $key');
      return file.path;
    }
    _pushLocalEvent('下载音频: $key');
    await _dio.download(url, file.path, options: Options(receiveTimeout: const Duration(seconds: 15)));
    if (await file.exists() && await file.length() > 0) {
      return file.path;
    }
    return null;
  }

  Future<void> _ensurePlayerContexts() async {
    if (!_useAudioContext) return;
    await _stemPlayer.setAudioContext();
  }

  AudioContext? _buildLetterAudioContext() {
    if (!_useAudioContext) return null;
    return AudioContext(
      android: AudioContextAndroid(
        isSpeakerphoneOn: false,
        stayAwake: false,
        contentType: AndroidContentType.sonification,
        usageType: AndroidUsageType.game,
        audioFocus: AndroidAudioFocus.none,
      ),
      iOS: AudioContextIOS(
        category: AVAudioSessionCategory.playback,
        options: <AVAudioSessionOptions>{AVAudioSessionOptions.mixWithOthers},
      ),
    );
  }

  Future<void> _stopAllPlayback({String source = 'manual-stop'}) async {
    _pushLocalEvent('停止全部播放: $source');
    // #region debug-point E:stop-all
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'E',
      location: 'alphabet_audio_stress_page.dart:stopAllPlayback',
      msg: 'stop all playback requested',
      data: <String, dynamic>{'source': source, 'session': _stressSession},
    ));
    // #endregion
    try {
      await _stemPlayer.stop();
    } catch (_) {}
    await SingletonPlayFileOrNet.stop();
  }

  Future<void> _startStemAudio({required String source, required int session}) async {
    if (session != _stressSession) return;
    _activeTraceId = AudioDebugReporter.traceId('stem');
    _pushLocalEvent('题干开始请求: $source');
    await _ensurePlayerContexts();
    if (session != _stressSession) return;
    // #region debug-point B:stem-request
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'B',
      location: 'alphabet_audio_stress_page.dart:startStemAudio',
      msg: 'stem play requested',
      traceId: _activeTraceId,
      data: <String, dynamic>{'source': source, 'useAudioContext': _useAudioContext},
    ));
    // #endregion
    try {
      if (mounted) {
        setState(() {
          _status = '题干播放中';
        });
      }
      if (session != _stressSession) return;
      await _stemPlayer.stop();
      await _stemPlayer.playFileOrNet(
        filePath: _localAudioPaths['stem'],
        url: _stemAudioUrl,
        playbackRate: 1.0,
      );
      if (session != _stressSession) return;
      _pushLocalEvent('题干已启动: $source');
      // #region debug-point B:stem-started
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'B',
        location: 'alphabet_audio_stress_page.dart:startStemAudio',
        msg: 'stem play started',
        traceId: _activeTraceId,
        data: <String, dynamic>{'source': source},
      ));
      // #endregion
    } catch (e) {
      _pushLocalEvent('题干播放异常: $e');
      // #region debug-point B:stem-failed
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'B',
        location: 'alphabet_audio_stress_page.dart:startStemAudio',
        msg: 'stem play threw',
        traceId: _activeTraceId,
        data: <String, dynamic>{'source': source, 'error': e.toString()},
      ));
      // #endregion
    } finally {
      _status = _autoStressRunning ? '自动压测中' : '题干已启动';
      _refreshUiThrottled();
    }
  }

  Future<void> _playLetter(String letter, {required String source, required int session}) async {
    if (session != _stressSession) return;
    final QuizLettersModel? model = _letters[letter.toLowerCase()];
    final String traceId = AudioDebugReporter.traceId('letter-$letter');
    _pushLocalEvent('字母请求: $letter from=$source');
    // #region debug-point C:before-stop-main
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'C',
      location: 'alphabet_audio_stress_page.dart:playLetter',
      msg: 'before triggering overlap letter play',
      traceId: traceId,
      data: <String, dynamic>{'letter': letter, 'source': source, 'stemPlayingBeforeStop': _stemPlaying},
    ));
    // #endregion
    if (model == null || ((model.audioUrl ?? '').isEmpty && (model.audioFileUrl ?? '').isEmpty)) {
      _pushLocalEvent('字母资源缺失: $letter');
      // #region debug-point C:letter-missing
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'C',
        location: 'alphabet_audio_stress_page.dart:playLetter',
        msg: 'letter audio missing',
        traceId: traceId,
        data: <String, dynamic>{'letter': letter, 'source': source},
      ));
      // #endregion
      return;
    }
    try {
      // #region debug-point C:letter-play-request
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'C',
        location: 'alphabet_audio_stress_page.dart:playLetter',
        msg: 'letter overlap play requested',
        traceId: traceId,
        data: <String, dynamic>{'letter': letter, 'source': source, 'audioUrl': model.audioUrl, 'audioFileUrl': model.audioFileUrl, 'localFilePath': _localAudioPaths['letter-$letter']},
      ));
      // #endregion
      if (session != _stressSession) return;
      unawaited(SingletonPlayFileOrNet.playFileOrNet(
        filePath: _localAudioPaths['letter-$letter'] ?? model.audioFileUrl,
        url: model.audioUrl,
        playbackRate: 1.0,
        isMain: false,
        ctx: _buildLetterAudioContext(),
      ));
      _pushLocalEvent('字母已触发: $letter from=$source');
      // #region debug-point C:letter-play-triggered
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'C',
        location: 'alphabet_audio_stress_page.dart:playLetter',
        msg: 'letter overlap play triggered',
        traceId: traceId,
        data: <String, dynamic>{'letter': letter, 'source': source},
      ));
      // #endregion
    } catch (e) {
      _pushLocalEvent('字母异常: $letter error=$e');
      // #region debug-point C:letter-play-failed
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'C',
        location: 'alphabet_audio_stress_page.dart:playLetter',
        msg: 'letter single play threw',
        traceId: traceId,
        data: <String, dynamic>{'letter': letter, 'source': source, 'error': e.toString()},
      ));
      // #endregion
    }
  }

  Future<void> _runSingleStressBurst() async {
    final int session = ++_stressSession;
    unawaited(_startStemAudio(source: 'manual-burst', session: session));
    for (int i = 0; i < _lettersPerRound; i++) {
      if (session != _stressSession) return;
      await Future<void>.delayed(Duration(milliseconds: _nextLetterGapMs()));
      unawaited(_playLetter(_targetWord[_random.nextInt(_targetWord.length)], source: 'manual-burst-$i', session: session));
    }
  }

  int _nextLetterGapMs() {
    if (_letterGapMaxMs <= _letterGapMinMs) return _letterGapMinMs;
    return _letterGapMinMs + _random.nextInt(_letterGapMaxMs - _letterGapMinMs + 1);
  }

  int _nextBurstGapMs() {
    if (_burstGapMaxMs <= _burstGapMinMs) return _burstGapMinMs;
    return _burstGapMinMs + _random.nextInt(_burstGapMaxMs - _burstGapMinMs + 1);
  }

  bool _shouldRunBurstForRound(int round) {
    return _burstEnabled && _burstEveryRounds > 0 && round > 0 && round % _burstEveryRounds == 0 && _burstLetterCount > 0;
  }

  Future<void> _runAutoRound({required int session, required int round}) async {
    unawaited(_startStemAudio(source: 'auto-round-$round', session: session));
    for (int i = 0; i < _lettersPerRound; i++) {
      if (!_autoStressRunning || session != _stressSession) return;
      await Future<void>.delayed(Duration(milliseconds: _nextLetterGapMs()));
      unawaited(_playLetter(_targetWord[_random.nextInt(_targetWord.length)], source: 'auto-round-$round-$i', session: session));
    }
    if (_shouldRunBurstForRound(round)) {
      _pushLocalEvent('突刺开始: round=$round letters=$_burstLetterCount');
      // #region debug-point E:burst-start
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'E',
        location: 'alphabet_audio_stress_page.dart:runAutoRound',
        msg: 'burst round started',
        data: <String, dynamic>{'round': round, 'burstLetterCount': _burstLetterCount, 'burstGapMinMs': _burstGapMinMs, 'burstGapMaxMs': _burstGapMaxMs},
      ));
      // #endregion
      unawaited(_startStemAudio(source: 'burst-round-$round', session: session));
      for (int i = 0; i < _burstLetterCount; i++) {
        if (!_autoStressRunning || session != _stressSession) return;
        await Future<void>.delayed(Duration(milliseconds: _nextBurstGapMs()));
        unawaited(_playLetter(_targetWord[_random.nextInt(_targetWord.length)], source: 'burst-round-$round-$i', session: session));
      }
    }
  }

  void _applyPreset({
    required int rounds,
    required int lettersPerRound,
    required int roundIntervalMs,
    required int letterGapMinMs,
    required int letterGapMaxMs,
    required bool burstEnabled,
    required int burstEveryRounds,
    required int burstLetterCount,
    required int burstGapMinMs,
    required int burstGapMaxMs,
    required bool allowRoundOverlap,
    required bool infinite,
  }) {
    setState(() {
      _targetAutoRounds = rounds;
      _lettersPerRound = lettersPerRound;
      _roundIntervalMs = roundIntervalMs;
      _letterGapMinMs = letterGapMinMs;
      _letterGapMaxMs = letterGapMaxMs;
      _burstEnabled = burstEnabled;
      _burstEveryRounds = burstEveryRounds;
      _burstLetterCount = burstLetterCount;
      _burstGapMinMs = burstGapMinMs;
      _burstGapMaxMs = burstGapMaxMs;
      _allowRoundOverlap = allowRoundOverlap;
      _autoStressInfinite = infinite;
    });
    _pushLocalEvent('切换压测预设: rounds=${infinite ? "INF" : rounds}, letters=$lettersPerRound, interval=${roundIntervalMs}ms, gap=$letterGapMinMs-$letterGapMaxMs, burst=$burstEnabled/$burstEveryRounds/$burstLetterCount, overlap=$allowRoundOverlap');
    // #region debug-point E:preset-changed
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'E',
      location: 'alphabet_audio_stress_page.dart:applyPreset',
      msg: 'stress preset changed',
      data: <String, dynamic>{
        'rounds': infinite ? -1 : rounds,
        'lettersPerRound': lettersPerRound,
        'roundIntervalMs': roundIntervalMs,
        'letterGapMinMs': letterGapMinMs,
        'letterGapMaxMs': letterGapMaxMs,
        'burstEnabled': burstEnabled,
        'burstEveryRounds': burstEveryRounds,
        'burstLetterCount': burstLetterCount,
        'burstGapMinMs': burstGapMinMs,
        'burstGapMaxMs': burstGapMaxMs,
        'allowRoundOverlap': allowRoundOverlap,
        'infinite': infinite,
      },
    ));
    // #endregion
  }

  Future<void> _toggleAutoStress() async {
    if (_autoStressRunning) {
      _autoTimer?.cancel();
      _stressSession++;
      _roundRunning = false;
      if (mounted) {
        setState(() {
          _autoStressRunning = false;
          _status = '自动压测已停止';
        });
      }
      await _stopAllPlayback(source: 'toggle-stop');
      _pushLocalEvent('自动压测停止');
      // #region debug-point E:auto-stop
      unawaited(AudioDebugReporter.report(
        hypothesisId: 'E',
        location: 'alphabet_audio_stress_page.dart:toggleAutoStress',
        msg: 'auto stress stopped',
        data: <String, dynamic>{'rounds': _autoRounds},
      ));
      // #endregion
      return;
    }
    _autoRounds = 0;
    final int session = ++_stressSession;
    if (mounted) {
      setState(() {
        _autoStressRunning = true;
        _status = '自动压测中';
      });
    }
    _pushLocalEvent('自动压测开始');
    // #region debug-point E:auto-start
    unawaited(AudioDebugReporter.report(
      hypothesisId: 'E',
      location: 'alphabet_audio_stress_page.dart:toggleAutoStress',
      msg: 'auto stress started',
      data: <String, dynamic>{
        'useAudioContext': _useAudioContext,
        'targetRounds': _autoStressInfinite ? -1 : _targetAutoRounds,
        'lettersPerRound': _lettersPerRound,
        'roundIntervalMs': _roundIntervalMs,
        'letterGapMinMs': _letterGapMinMs,
        'letterGapMaxMs': _letterGapMaxMs,
        'burstEnabled': _burstEnabled,
        'burstEveryRounds': _burstEveryRounds,
        'burstLetterCount': _burstLetterCount,
        'burstGapMinMs': _burstGapMinMs,
        'burstGapMaxMs': _burstGapMaxMs,
        'allowRoundOverlap': _allowRoundOverlap,
        'infinite': _autoStressInfinite,
      },
    ));
    // #endregion
    _autoTimer = Timer.periodic(Duration(milliseconds: _roundIntervalMs), (Timer timer) async {
      if (!_autoStressRunning || session != _stressSession) return;
      if (!_allowRoundOverlap && _roundRunning) return;
      _roundRunning = true;
      _autoRounds++;
      _status = '自动压测第 $_autoRounds 轮';
      _refreshUiThrottled();
      try {
        await _runAutoRound(session: session, round: _autoRounds);
        if (!_autoStressInfinite && _autoRounds >= _targetAutoRounds) {
          await _toggleAutoStress();
        }
      } finally {
        _roundRunning = false;
      }
    });
  }

  void _pushLocalEvent(String line) {
    final String record = '${DateTime.now().toIso8601String().substring(11, 23)} $line';
    if (!_showEventFeed) return;
    _eventLines.insert(0, record);
    if (_eventLines.length > 40) {
      _eventLines.removeRange(40, _eventLines.length);
    }
    if (!mounted || _eventFlushScheduled) return;
    _eventFlushScheduled = true;
    _eventFlushTimer?.cancel();
    _eventFlushTimer = Timer(const Duration(milliseconds: 250), () {
      _eventFlushScheduled = false;
      if (!mounted) return;
      setState(() {});
    });
  }

  void _refreshUiThrottled({bool force = false}) {
    if (!mounted) return;
    final DateTime now = DateTime.now();
    if (!force && now.difference(_lastUiRefreshAt) < const Duration(seconds: 1)) return;
    _lastUiRefreshAt = now;
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Alphabet Audio Stress'),
        actions: <Widget>[
          IconButton(
            onPressed: _loading ? null : _loadLetterAudios,
            icon: const Icon(Icons.refresh),
          ),
        ],
      ),
      body: SafeArea(
        child: Column(
          children: <Widget>[
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('初始化 AudioContext'),
                    subtitle: const Text('关闭时更接近当前高发题型；打开后可对照观察安卓是否更稳定'),
                    value: _useAudioContext,
                    onChanged: (bool value) {
                      setState(() {
                        _useAudioContext = value;
                      });
                    },
                  ),
                  const SizedBox(height: 8),
                  Text('状态: $_status'),
                  Text('字母资源数: ${_letters.length}'),
                  Text('本地缓存数: ${_localAudioPaths.length}'),
                  Text('自动轮次: $_autoRounds'),
                  Text('目标轮次: ${_autoStressInfinite ? "无限直到停止" : _targetAutoRounds}'),
                  Text('每轮字母: $_lettersPerRound'),
                  Text('轮间隔: ${_roundIntervalMs}ms'),
                  Text('字母间隔: $_letterGapMinMs-$_letterGapMaxMs ms'),
                  Text('突刺模式: ${_burstEnabled ? "每 $_burstEveryRounds 轮插入 $_burstLetterCount 个快速字母" : "关闭"}'),
                  Text('轮次重叠: ${_allowRoundOverlap ? "开启" : "关闭"}'),
                  const Text('当前模型: 题干启动后不等待完成，字母可连续重叠播放，也可与题干同时播放'),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 8,
                    runSpacing: 8,
                    children: <Widget>[
                      OutlinedButton(
                        onPressed: _autoStressRunning ? null : () => _applyPreset(
                          rounds: 30,
                          lettersPerRound: 10,
                          roundIntervalMs: 1500,
                          letterGapMinMs: 25,
                          letterGapMaxMs: 50,
                          burstEnabled: false,
                          burstEveryRounds: 0,
                          burstLetterCount: 0,
                          burstGapMinMs: 0,
                          burstGapMaxMs: 0,
                          allowRoundOverlap: false,
                          infinite: false,
                        ),
                        child: const Text('标准 30 轮'),
                      ),
                      OutlinedButton(
                        onPressed: _autoStressRunning ? null : () => _applyPreset(
                          rounds: 900,
                          lettersPerRound: 3,
                          roundIntervalMs: 900,
                          letterGapMinMs: 140,
                          letterGapMaxMs: 260,
                          burstEnabled: true,
                          burstEveryRounds: 18,
                          burstLetterCount: 6,
                          burstGapMinMs: 16,
                          burstGapMaxMs: 32,
                          allowRoundOverlap: false,
                          infinite: false,
                        ),
                        child: const Text('慢性 15 分钟'),
                      ),
                      OutlinedButton(
                        onPressed: _autoStressRunning ? null : () => _applyPreset(
                          rounds: 120,
                          lettersPerRound: 18,
                          roundIntervalMs: 900,
                          letterGapMinMs: 8,
                          letterGapMaxMs: 20,
                          burstEnabled: false,
                          burstEveryRounds: 0,
                          burstLetterCount: 0,
                          burstGapMinMs: 0,
                          burstGapMaxMs: 0,
                          allowRoundOverlap: false,
                          infinite: false,
                        ),
                        child: const Text('增强 120 轮'),
                      ),
                      OutlinedButton(
                        onPressed: _autoStressRunning ? null : () => _applyPreset(
                          rounds: 300,
                          lettersPerRound: 26,
                          roundIntervalMs: 450,
                          letterGapMinMs: 3,
                          letterGapMaxMs: 10,
                          burstEnabled: false,
                          burstEveryRounds: 0,
                          burstLetterCount: 0,
                          burstGapMinMs: 0,
                          burstGapMaxMs: 0,
                          allowRoundOverlap: true,
                          infinite: false,
                        ),
                        child: const Text('极限 300 轮'),
                      ),
                      OutlinedButton(
                        onPressed: _autoStressRunning ? null : () => _applyPreset(
                          rounds: 999999,
                          lettersPerRound: 4,
                          roundIntervalMs: 850,
                          letterGapMinMs: 120,
                          letterGapMaxMs: 220,
                          burstEnabled: true,
                          burstEveryRounds: 24,
                          burstLetterCount: 8,
                          burstGapMinMs: 10,
                          burstGapMaxMs: 24,
                          allowRoundOverlap: true,
                          infinite: true,
                        ),
                        child: const Text('慢性 无限 Soak'),
                      ),
                    ],
                  ),
                  const SizedBox(height: 12),
                  Wrap(
                    spacing: 12,
                    runSpacing: 12,
                    children: <Widget>[
                      ElevatedButton(
                        onPressed: _loading || _prefetching ? null : _prefetchAudioFiles,
                        child: Text(_prefetching ? '下载中...' : '重新预下载'),
                      ),
                      ElevatedButton(
                        onPressed: _loading ? null : () {
                          final int session = ++_stressSession;
                          unawaited(_startStemAudio(source: 'manual-button', session: session));
                        },
                        child: const Text('只播题干'),
                      ),
                      ElevatedButton(
                        onPressed: _loading ? null : _runSingleStressBurst,
                        child: const Text('手动压一轮'),
                      ),
                      ElevatedButton(
                        onPressed: _loading ? null : _toggleAutoStress,
                        child: Text(_autoStressRunning ? '停止自动压测' : '启动自动压测'),
                      ),
                      ElevatedButton(
                        onPressed: _loading ? null : () => _stopAllPlayback(source: 'manual-button'),
                        child: const Text('立即停播'),
                      ),
                      ElevatedButton(
                        onPressed: () {
                          SystemChannels.platform.invokeMethod<void>('SystemNavigator.pop');
                        },
                        child: const Text('退出页面'),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Wrap(
                spacing: 8,
                runSpacing: 8,
                children: _targetWord.map((String letter) {
                  return OutlinedButton(
                    onPressed: _letters.containsKey(letter) ? () {
                      final int session = ++_stressSession;
                      unawaited(_playLetter(letter, source: 'manual-grid', session: session));
                    } : null,
                    child: Text(letter.toUpperCase()),
                  );
                }).toList(),
              ),
            ),
            const SizedBox(height: 12),
            if (_showEventFeed) ...<Widget>[
              const Divider(height: 1),
              Expanded(
                child: ListView.builder(
                  reverse: false,
                  padding: const EdgeInsets.all(16),
                  itemCount: _eventLines.length,
                  itemBuilder: (BuildContext context, int index) {
                    return Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(
                        _eventLines[index],
                        style: const TextStyle(fontSize: 12, fontFamily: 'monospace'),
                      ),
                    );
                  },
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
