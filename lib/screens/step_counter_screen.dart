import 'dart:async';

import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:percent_indicator/percent_indicator.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:pedometer/pedometer.dart';
import 'package:shared_preferences/shared_preferences.dart';

class StepCounterScreen extends StatefulWidget {
  const StepCounterScreen({super.key});

  @override
  State<StepCounterScreen> createState() => _StepCounterScreenState();
}

class _StepCounterScreenState extends State<StepCounterScreen> {
  static const _kStepsToday = 'steps_today';
  static const _kStepsTotal = 'steps_total';
  static const _kDailyGoal = 'daily_goal';
  static const _kIndoorMode = 'indoor_mode';
  static const _kStepLength = 'step_length';
  static const _kActiveSeconds = 'active_seconds';
  static const _kLastSensorValue = 'last_sensor_value';
  static const _kLastDate = 'last_date';

  int _stepsToday = 0;
  int _stepsTotal = 0;
  int _dailyGoal = 10000;
  String _status = 'جاهز للعد';
  DateTime _lastUpdated = DateTime.now();

  bool _isCounting = true;
  bool _hasPermission = false;
  bool _indoorMode = true;

  double _stepLengthMeters = 0.75;

  Duration _activeTime = Duration.zero;
  DateTime? _lastStepTime;

  int _sessionSteps = 0;
  DateTime? _sessionStart;
  final List<WalkSession> _sessions = [];

  List<DailyStepData> _weeklyStats = [];

  StreamSubscription<StepCount>? _stepSubscription;
  int? _lastSensorValue;

  @override
  void initState() {
    super.initState();
    _seedWeeklyStats();
    _initializeCounter();
  }

  @override
  void dispose() {
    _stepSubscription?.cancel();
    super.dispose();
  }

  Future<void> _initializeCounter() async {
    await _loadState();
    await _requestPermissions();
    if (_hasPermission) {
      _startStepListening();
    }
  }

  String _todayKey() {
    final now = DateTime.now();
    return '${now.year}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();

    final savedDate = prefs.getString(_kLastDate);
    final today = _todayKey();

    setState(() {
      _stepsToday = savedDate == today ? (prefs.getInt(_kStepsToday) ?? 0) : 0;
      _stepsTotal = prefs.getInt(_kStepsTotal) ?? 0;
      _dailyGoal = prefs.getInt(_kDailyGoal) ?? 10000;
      _indoorMode = prefs.getBool(_kIndoorMode) ?? true;
      _stepLengthMeters =
          prefs.getDouble(_kStepLength) ?? (_indoorMode ? 0.73 : 0.80);
      _activeTime = Duration(seconds: prefs.getInt(_kActiveSeconds) ?? 0);
      _lastSensorValue = prefs.getInt(_kLastSensorValue);
      _updateTodayInWeekly();
      _smartSuggestGoal();
    });

    if (savedDate != today) {
      await _resetForNewDay();
    }
  }

  Future<void> _saveState() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_kStepsToday, _stepsToday);
    await prefs.setInt(_kStepsTotal, _stepsTotal);
    await prefs.setInt(_kDailyGoal, _dailyGoal);
    await prefs.setBool(_kIndoorMode, _indoorMode);
    await prefs.setDouble(_kStepLength, _stepLengthMeters);
    await prefs.setInt(_kActiveSeconds, _activeTime.inSeconds);
    if (_lastSensorValue != null) {
      await prefs.setInt(_kLastSensorValue, _lastSensorValue!);
    }
    await prefs.setString(_kLastDate, _todayKey());
  }

  Future<void> _resetForNewDay() async {
    setState(() {
      _stepsToday = 0;
      _activeTime = Duration.zero;
      _sessionSteps = 0;
      _sessionStart = DateTime.now();
      _updateTodayInWeekly();
    });
    await _saveState();
  }

  Future<void> _requestPermissions() async {
    final statuses = await [
      Permission.activityRecognition,
      Permission.sensors,
    ].request();

    final activityStatus = statuses[Permission.activityRecognition];
    final sensorsStatus = statuses[Permission.sensors];

    final granted =
        (activityStatus?.isGranted ?? false) ||
        (sensorsStatus?.isGranted ?? false);

    final permanentlyDenied =
        (activityStatus?.isPermanentlyDenied ?? false) ||
        (sensorsStatus?.isPermanentlyDenied ?? false);

    setState(() {
      _hasPermission = granted;
      if (granted) {
        _status = 'العداد يعمل الآن - ابدأ المشي';
      } else if (permanentlyDenied) {
        _status = 'الإذن مرفوض نهائيًا. فعّل إذن النشاط من إعدادات التطبيق';
      } else {
        _status = 'يحتاج إذن النشاط البدني لحساب الخطوات';
      }
    });
  }

  void _startStepListening() {
    _stepSubscription?.cancel();
    _sessionStart = DateTime.now();

    _stepSubscription = Pedometer.stepCountStream.listen(
      _onStepCount,
      onError: (error) {
        if (!mounted) return;
        setState(() {
          _status = 'تعذر قراءة مستشعر الخطوات';
        });
      },
      cancelOnError: false,
    );
  }

  Future<void> _onStepCount(StepCount event) async {
    if (!_isCounting) {
      return;
    }

    final now = DateTime.now();
    final today = _todayKey();

    final prefs = await SharedPreferences.getInstance();
    final savedDate = prefs.getString(_kLastDate);
    if (savedDate != null && savedDate != today) {
      await _resetForNewDay();
    }

    // More reliable than baseline: count only positive sensor deltas.
    _lastSensorValue ??= event.steps;

    int delta = event.steps - _lastSensorValue!;
    if (delta < 0) {
      // Device reboot or sensor reset.
      delta = 0;
    }

    _lastSensorValue = event.steps;

    if (delta == 0) {
      await _saveState();
      return;
    }

    Duration addedActive = const Duration(seconds: 1);
    if (_lastStepTime != null) {
      final gap = now.difference(_lastStepTime!);
      if (gap.inSeconds <= 3) {
        addedActive = gap;
      }
    }

    setState(() {
      _stepsToday += delta;
      _stepsTotal += delta;
      _sessionSteps += delta;
      _lastStepTime = now;
      _lastUpdated = now;
      _activeTime += addedActive;
      _status = 'نشط';
      _updateTodayInWeekly();
    });

    await _saveState();
  }

  void _seedWeeklyStats() {
    final now = DateTime.now();
    const names = [
      'السبت',
      'الأحد',
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
    ];

    _weeklyStats = List.generate(7, (i) {
      return DailyStepData(
        day: names[i],
        steps: 0,
        date: now.subtract(Duration(days: 6 - i)),
      );
    });

    _weeklyStats[6] = DailyStepData(
      day: _weekdayAr(now.weekday),
      steps: _stepsToday,
      date: now,
    );
  }

  void _updateTodayInWeekly() {
    final todayName = _weekdayAr(DateTime.now().weekday);
    final idx = _weeklyStats.indexWhere((e) => e.day == todayName);

    if (idx == -1) {
      _weeklyStats.add(
        DailyStepData(day: todayName, steps: _stepsToday, date: DateTime.now()),
      );
      if (_weeklyStats.length > 7) {
        _weeklyStats = _weeklyStats.sublist(_weeklyStats.length - 7);
      }
      return;
    }

    _weeklyStats[idx] = DailyStepData(
      day: todayName,
      steps: _stepsToday,
      date: DateTime.now(),
    );
  }

  void _toggleCounting() {
    setState(() => _isCounting = !_isCounting);

    if (!_isCounting) {
      _closeCurrentSession();
      _status = 'متوقف';
    } else {
      _sessionStart = DateTime.now();
      _sessionSteps = 0;
      _status = 'نشط';
    }
  }

  void _closeCurrentSession() {
    final start = _sessionStart;
    if (start == null || _sessionSteps == 0) return;

    final end = DateTime.now();
    final duration = end.difference(start);

    _sessions.insert(
      0,
      WalkSession(
        startedAt: start,
        endedAt: end,
        steps: _sessionSteps,
        distanceKm: _distanceFromSteps(_sessionSteps),
        duration: duration,
      ),
    );

    if (_sessions.length > 20) {
      _sessions.removeLast();
    }

    _sessionSteps = 0;
    _sessionStart = null;
  }

  void _resetSteps() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إعادة تعيين'),
        content: const Text('سيتم تصفير خطوات اليوم والجلسة الحالية فقط.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                _stepsToday = 0;
                _activeTime = Duration.zero;
                _sessionSteps = 0;
                _sessionStart = DateTime.now();
                _lastSensorValue = null;
                _updateTodayInWeekly();
              });
              Navigator.pop(context);
              unawaited(_saveState());
            },
            child: const Text('تأكيد', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _updateGoal() {
    final controller = TextEditingController(text: _dailyGoal.toString());

    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تحديد الهدف اليومي'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: controller,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(
                hintText: 'عدد الخطوات',
                suffixText: 'خطوة',
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            const SizedBox(height: 10),
            Wrap(
              spacing: 8,
              children: [
                _goalPreset(6000, controller),
                _goalPreset(8000, controller),
                _goalPreset(10000, controller),
                _goalPreset(12000, controller),
              ],
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              final value = int.tryParse(controller.text.trim());
              if (value != null && value > 0) {
                setState(() => _dailyGoal = value);
                unawaited(_saveState());
              }
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  Widget _goalPreset(int goal, TextEditingController c) {
    return ChoiceChip(
      label: Text('$goal'),
      selected: _dailyGoal == goal,
      onSelected: (_) => c.text = '$goal',
      selectedColor: const Color(0xFF8BC34A),
      labelStyle: TextStyle(
        color: _dailyGoal == goal ? Colors.white : Colors.black,
      ),
    );
  }

  void _smartSuggestGoal() {
    if (_weeklyStats.isEmpty) return;
    final avg =
        _weeklyStats.fold<int>(0, (s, d) => s + d.steps) ~/ _weeklyStats.length;
    final suggested = ((avg * 1.08) ~/ 250) * 250;
    _dailyGoal = suggested.clamp(6000, 16000);
  }

  double _distanceFromSteps(int steps) {
    return (steps * _stepLengthMeters) / 1000;
  }

  double get _distanceKm => _distanceFromSteps(_stepsToday);

  double get _calories => _stepsToday * (_indoorMode ? 0.038 : 0.042);

  int get _activeMinutes => _activeTime.inMinutes;

  int get _streakDays {
    final minTarget = (_dailyGoal * 0.8).round();
    int streak = 0;
    for (int i = _weeklyStats.length - 1; i >= 0; i--) {
      if (_weeklyStats[i].steps >= minTarget) {
        streak++;
      } else {
        break;
      }
    }
    return streak;
  }

  List<_BadgeInfo> get _badges {
    final list = <_BadgeInfo>[];
    if (_stepsToday >= 5000) {
      list.add(const _BadgeInfo('5K', Icons.workspace_premium));
    }
    if (_stepsToday >= 8000) {
      list.add(const _BadgeInfo('8K', Icons.emoji_events));
    }
    if (_stepsToday >= 10000) {
      list.add(const _BadgeInfo('10K', Icons.stars));
    }
    if (_stepsToday >= 15000) {
      list.add(const _BadgeInfo('15K', Icons.military_tech));
    }
    if (_streakDays >= 3) {
      list.add(const _BadgeInfo('Streak 3+', Icons.local_fire_department));
    }
    return list;
  }

  Color _progressColor(double progress) {
    if (progress < 0.35) return Colors.red;
    if (progress < 0.75) return Colors.orange;
    return Colors.green;
  }

  String _weekdayAr(int weekday) {
    const names = [
      'الاثنين',
      'الثلاثاء',
      'الأربعاء',
      'الخميس',
      'الجمعة',
      'السبت',
      'الأحد',
    ];
    return names[weekday - 1];
  }

  @override
  Widget build(BuildContext context) {
    final progress = (_stepsToday / _dailyGoal).clamp(0.0, 1.0);

    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'عداد الخطوات',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: const Color(0xFF8BC34A),
        actions: [
          IconButton(
            icon: const Icon(Icons.flag_outlined),
            onPressed: _updateGoal,
            tooltip: 'الهدف',
          ),
          IconButton(
            icon: Icon(_isCounting ? Icons.pause : Icons.play_arrow),
            onPressed: _toggleCounting,
            tooltip: _isCounting ? 'إيقاف' : 'تشغيل',
          ),
        ],
      ),
      body: Container(
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              const Color(0xFF8BC34A).withValues(alpha: 0.08),
              Colors.white,
            ],
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            children: [
              if (!_hasPermission) _permissionBanner(),
              _mainCounter(progress),
              const SizedBox(height: 14),
              _performanceRow(),
              const SizedBox(height: 14),
              _weeklyAnalytics(),
              const SizedBox(height: 14),
              _badgesSection(),
              const SizedBox(height: 14),
              _sessionsSection(),
              const SizedBox(height: 14),
              _tipsSection(),
              const SizedBox(height: 24),
            ],
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _resetSteps,
        backgroundColor: const Color(0xFF8BC34A),
        icon: const Icon(Icons.restart_alt),
        label: const Text('تصفير اليوم'),
      ),
    );
  }

  Widget _permissionBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.orange.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.orange.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.info, color: Colors.orange.shade700),
          const SizedBox(width: 8),
          Expanded(
            child: Text(
              _status,
              style: TextStyle(
                color: Colors.orange.shade800,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          TextButton(onPressed: _requestPermissions, child: const Text('منح')),
          TextButton(
            onPressed: openAppSettings,
            child: const Text('الإعدادات'),
          ),
        ],
      ),
    );
  }

  Widget _mainCounter(double progress) {
    return Container(
      padding: const EdgeInsets.all(18),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(22),
        boxShadow: [
          BoxShadow(
            color: Colors.green.withValues(alpha: 0.10),
            blurRadius: 16,
            offset: const Offset(0, 6),
          ),
        ],
      ),
      child: Column(
        children: [
          CircularPercentIndicator(
            radius: 104,
            lineWidth: 14,
            percent: progress,
            progressColor: _progressColor(progress),
            backgroundColor: Colors.grey.shade200,
            circularStrokeCap: CircularStrokeCap.round,
            animation: true,
            center: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Text(
                  '$_stepsToday',
                  style: const TextStyle(
                    fontSize: 44,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'خطوة',
                  style: TextStyle(fontSize: 15, color: Colors.grey),
                ),
                Text(
                  '${(progress * 100).toStringAsFixed(1)}%',
                  style: TextStyle(
                    color: _progressColor(progress),
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 14),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.flag, size: 18, color: Colors.orange),
              const SizedBox(width: 6),
              Text(
                'الهدف: $_dailyGoal خطوة',
                style: const TextStyle(fontWeight: FontWeight.w700),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (_stepsToday < _dailyGoal)
            Text(
              'باقي ${_dailyGoal - _stepsToday} خطوة',
              style: TextStyle(color: Colors.blue.shade800),
            )
          else
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Colors.green, Colors.lightGreen],
                ),
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '🎉 تم تحقيق الهدف',
                style: TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _performanceRow() {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Text(
                'الأداء اليومي',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              Text(
                'الإجمالي: $_stepsTotal',
                style: const TextStyle(fontSize: 12, color: Colors.grey),
              ),
              const SizedBox(width: 10),
              Switch.adaptive(
                value: _indoorMode,
                onChanged: (v) async {
                  setState(() {
                    _indoorMode = v;
                    _stepLengthMeters = v ? 0.73 : 0.80;
                  });
                  await _saveState();
                },
              ),
              Text(
                _indoorMode ? 'Indoor' : 'Outdoor',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 8),
          const SizedBox(height: 6),
          Align(
            alignment: Alignment.centerRight,
            child: Text(
              'آخر تحديث: ${DateFormat('hh:mm a').format(_lastUpdated)}',
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: _miniStat(
                  Icons.map,
                  '${_distanceKm.toStringAsFixed(2)} كم',
                  'المسافة',
                  Colors.blue,
                ),
              ),
              Expanded(
                child: _miniStat(
                  Icons.local_fire_department,
                  _calories.toStringAsFixed(0),
                  'سعرة',
                  Colors.orange,
                ),
              ),
              Expanded(
                child: _miniStat(
                  Icons.timer,
                  '$_activeMinutes د',
                  'وقت نشط',
                  Colors.purple,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _miniStat(IconData icon, String value, String title, Color color) {
    return Column(
      children: [
        CircleAvatar(
          radius: 22,
          backgroundColor: color.withValues(alpha: 0.1),
          child: Icon(icon, color: color),
        ),
        const SizedBox(height: 6),
        Text(
          value,
          style: TextStyle(fontWeight: FontWeight.bold, color: color),
        ),
        Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
      ],
    );
  }

  Widget _weeklyAnalytics() {
    final maxStepsRaw = _weeklyStats.isEmpty
        ? 0
        : _weeklyStats.map((e) => e.steps).reduce((a, b) => a > b ? a : b);
    final maxSteps = maxStepsRaw <= 0 ? 1 : maxStepsRaw;
    final avg = _weeklyStats.isEmpty
        ? 0
        : _weeklyStats.fold<int>(0, (s, d) => s + d.steps) ~/
              _weeklyStats.length;

    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'التحليل الأسبوعي',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const Spacer(),
              TextButton.icon(
                onPressed: () async {
                  setState(_smartSuggestGoal);
                  await _saveState();
                  if (!mounted) return;
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text('تم اقتراح هدف جديد: $_dailyGoal خطوة'),
                    ),
                  );
                },
                icon: const Icon(Icons.auto_graph, size: 16),
                label: const Text('هدف ذكي'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            'متوسط الأسبوع: $avg خطوة/يوم',
            style: const TextStyle(color: Colors.grey),
          ),
          const SizedBox(height: 12),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: _weeklyStats
                .map(
                  (d) => Expanded(
                    child: Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 3),
                      child: Column(
                        children: [
                          Container(
                            height: 78 * (d.steps / maxSteps),
                            decoration: BoxDecoration(
                              color: const Color(
                                0xFF8BC34A,
                              ).withValues(alpha: 0.8),
                              borderRadius: BorderRadius.circular(8),
                            ),
                          ),
                          const SizedBox(height: 5),
                          Text(
                            d.day.substring(0, 2),
                            style: const TextStyle(fontSize: 11),
                          ),
                        ],
                      ),
                    ),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _badgesSection() {
    final badges = _badges;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Text(
                'الإنجازات',
                style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
              ),
              const SizedBox(width: 8),
              if (_streakDays > 0)
                Chip(
                  label: Text('Streak $_streakDays'),
                  avatar: const Icon(
                    Icons.local_fire_department,
                    size: 16,
                    color: Colors.deepOrange,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 8),
          if (badges.isEmpty)
            const Text(
              'ابدأ المشي للحصول على شارات الإنجاز.',
              style: TextStyle(color: Colors.grey),
            )
          else
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: badges
                  .map(
                    (b) => Chip(
                      avatar: Icon(
                        b.icon,
                        size: 16,
                        color: Colors.amber.shade800,
                      ),
                      label: Text(b.label),
                      backgroundColor: Colors.amber.shade50,
                    ),
                  )
                  .toList(),
            ),
        ],
      ),
    );
  }

  Widget _sessionsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'جلسات المشي',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (_sessions.isEmpty)
            const Text(
              'لا توجد جلسات محفوظة بعد.',
              style: TextStyle(color: Colors.grey),
            )
          else
            ..._sessions
                .take(3)
                .map(
                  (s) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(
                      Icons.directions_walk,
                      color: Color(0xFF8BC34A),
                    ),
                    title: Text(
                      '${s.steps} خطوة • ${s.distanceKm.toStringAsFixed(2)} كم',
                    ),
                    subtitle: Text(
                      '${DateFormat('hh:mm a').format(s.startedAt)} - ${DateFormat('hh:mm a').format(s.endedAt)}',
                    ),
                    trailing: Text('${s.duration.inMinutes} د'),
                  ),
                ),
        ],
      ),
    );
  }

  Widget _tipsSection() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: const Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            '💡 نصائح الأداء',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          SizedBox(height: 8),
          Text('• امشِ 30 دقيقة يوميًا لرفع النشاط القلبي.'),
          Text('• احتفظ بالهاتف في الجيب لتحسين دقة العد.'),
          Text('• اجعل الهدف تدريجيًا وليس مفاجئًا.'),
        ],
      ),
    );
  }
}

class DailyStepData {
  final String day;
  final int steps;
  final DateTime date;

  DailyStepData({required this.day, required this.steps, required this.date});
}

class WalkSession {
  final DateTime startedAt;
  final DateTime endedAt;
  final int steps;
  final double distanceKm;
  final Duration duration;

  WalkSession({
    required this.startedAt,
    required this.endedAt,
    required this.steps,
    required this.distanceKm,
    required this.duration,
  });
}

class _BadgeInfo {
  final String label;
  final IconData icon;

  const _BadgeInfo(this.label, this.icon);
}
