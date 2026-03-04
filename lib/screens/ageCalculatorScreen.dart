import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class AgeCalculatorScreen extends StatefulWidget {
  const AgeCalculatorScreen({super.key});

  @override
  State<AgeCalculatorScreen> createState() => _AgeCalculatorScreenState();
}

class _AgeCalculatorScreenState extends State<AgeCalculatorScreen> {
  DateTime? _birthDate;
  DateTime _targetDate = DateTime.now();
  DateTime? _compareDate;

  bool _compareMode = false;

  AgeBreakdown? _ageData;
  NextBirthdayInfo? _nextBirthday;

  final List<AgeSnapshot> _history = [];

  @override
  void initState() {
    super.initState();
    _targetDate = _onlyDate(DateTime.now());
  }

  DateTime _onlyDate(DateTime date) =>
      DateTime(date.year, date.month, date.day);

  Future<void> _pickDate({
    required DateTime? current,
    required DateTime firstDate,
    required DateTime lastDate,
    required ValueChanged<DateTime> onPicked,
  }) async {
    final picked = await showDatePicker(
      context: context,
      initialDate: current ?? _onlyDate(DateTime.now()),
      firstDate: firstDate,
      lastDate: lastDate,
      builder: (context, child) {
        return Theme(
          data: Theme.of(context).copyWith(
            colorScheme: ColorScheme.light(primary: AppColors.primary),
          ),
          child: child!,
        );
      },
    );

    if (picked != null) {
      onPicked(_onlyDate(picked));
    }
  }

  void _recalculate() {
    if (_birthDate == null) {
      return;
    }

    if (_birthDate!.isAfter(_targetDate)) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('تاريخ الميلاد لا يمكن أن يكون بعد تاريخ الحساب'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      return;
    }

    final age = _calculateBetween(_birthDate!, _targetDate);
    final birthday = _buildNextBirthday(_birthDate!, _targetDate);

    setState(() {
      _ageData = age;
      _nextBirthday = birthday;
      _addToHistory();
    });
  }

  void _addToHistory() {
    if (_birthDate == null || _ageData == null) {
      return;
    }

    final snapshot = AgeSnapshot(
      birthDate: _birthDate!,
      targetDate: _targetDate,
      result: '${_ageData!.years}س ${_ageData!.months}ش ${_ageData!.days}ي',
      createdAt: DateTime.now(),
    );

    _history.insert(0, snapshot);
    if (_history.length > 5) {
      _history.removeLast();
    }
  }

  AgeBreakdown _calculateBetween(DateTime from, DateTime to) {
    var years = to.year - from.year;
    var months = to.month - from.month;
    var days = to.day - from.day;

    if (days < 0) {
      months -= 1;
      final previousMonthLastDay = DateTime(to.year, to.month, 0).day;
      days += previousMonthLastDay;
    }

    if (months < 0) {
      years -= 1;
      months += 12;
    }

    final duration = to.difference(from);
    final totalDays = duration.inDays;

    return AgeBreakdown(
      years: years,
      months: months,
      days: days,
      totalMonths: years * 12 + months,
      totalWeeks: totalDays ~/ 7,
      totalDays: totalDays,
      totalHours: duration.inHours,
      totalMinutes: duration.inMinutes,
    );
  }

  DateTime _safeDate(int year, int month, int day) {
    final lastDay = DateTime(year, month + 1, 0).day;
    return DateTime(year, month, day > lastDay ? lastDay : day);
  }

  NextBirthdayInfo _buildNextBirthday(DateTime birthDate, DateTime now) {
    var next = _safeDate(now.year, birthDate.month, birthDate.day);
    if (next.isBefore(now)) {
      next = _safeDate(now.year + 1, birthDate.month, birthDate.day);
    }

    final daysLeft = next.difference(now).inDays;
    return NextBirthdayInfo(
      date: next,
      daysLeft: daysLeft,
      weekdayName: _weekdayName(next.weekday),
    );
  }

  String _weekdayName(int weekday) {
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

  String _westernZodiac(DateTime date) {
    final m = date.month;
    final d = date.day;

    if ((m == 3 && d >= 21) || (m == 4 && d <= 19)) return 'الحمل';
    if ((m == 4 && d >= 20) || (m == 5 && d <= 20)) return 'الثور';
    if ((m == 5 && d >= 21) || (m == 6 && d <= 20)) return 'الجوزاء';
    if ((m == 6 && d >= 21) || (m == 7 && d <= 22)) return 'السرطان';
    if ((m == 7 && d >= 23) || (m == 8 && d <= 22)) return 'الأسد';
    if ((m == 8 && d >= 23) || (m == 9 && d <= 22)) return 'العذراء';
    if ((m == 9 && d >= 23) || (m == 10 && d <= 22)) return 'الميزان';
    if ((m == 10 && d >= 23) || (m == 11 && d <= 21)) return 'العقرب';
    if ((m == 11 && d >= 22) || (m == 12 && d <= 21)) return 'القوس';
    if ((m == 12 && d >= 22) || (m == 1 && d <= 19)) return 'الجدي';
    if ((m == 1 && d >= 20) || (m == 2 && d <= 18)) return 'الدلو';
    return 'الحوت';
  }

  String _chineseZodiac(int year) {
    const signs = [
      'القرد',
      'الديك',
      'الكلب',
      'الخنزير',
      'الفأر',
      'الثور',
      'النمر',
      'الأرنب',
      'التنين',
      'الثعبان',
      'الحصان',
      'الماعز',
    ];
    return signs[year % 12];
  }

  String _formatDate(DateTime date) {
    return '${date.day}/${date.month}/${date.year}';
  }

  Future<void> _copySummary() async {
    if (_ageData == null || _birthDate == null) {
      return;
    }

    final text =
        'العمر: ${_ageData!.years} سنة ${_ageData!.months} شهر ${_ageData!.days} يوم\n'
        'تاريخ الميلاد: ${_formatDate(_birthDate!)}\n'
        'تاريخ الحساب: ${_formatDate(_targetDate)}\n'
        'أيام حتى عيد الميلاد: ${_nextBirthday?.daysLeft ?? '-'}';

    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ النتيجة'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final comparisonData =
        _compareMode && _birthDate != null && _compareDate != null
        ? _calculateBetween(
            _birthDate!.isBefore(_compareDate!) ? _birthDate! : _compareDate!,
            _birthDate!.isBefore(_compareDate!) ? _compareDate! : _birthDate!,
          )
        : null;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text('حاسبة العمر', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFFDB2777),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _copySummary,
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _dateControlsCard(),
                  const SizedBox(height: 12),
                  if (_ageData != null) _mainAgeCard(),
                  if (_ageData != null) const SizedBox(height: 12),
                  if (_ageData != null) _nextBirthdayCard(),
                  if (_ageData != null) const SizedBox(height: 12),
                  if (_ageData != null) _totalsGrid(),
                  if (_ageData != null) const SizedBox(height: 12),
                  if (_ageData != null) _zodiacCard(),
                  if (_compareMode) const SizedBox(height: 12),
                  if (_compareMode) _compareCard(comparisonData),
                  if (_history.isNotEmpty) const SizedBox(height: 12),
                  if (_history.isNotEmpty) _historyCard(),
                ],
              ),
            ),
          ),
          const AdBannerWidget(
            margin: EdgeInsets.symmetric(vertical: 4),
            showCloseButton: true,
          ),
        ],
      ),
    );
  }

  Widget _dateControlsCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'إعدادات الحساب',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          _dateTile(
            title: 'تاريخ الميلاد',
            value: _birthDate == null
                ? 'لم يتم الاختيار'
                : _formatDate(_birthDate!),
            icon: Icons.cake_rounded,
            color: const Color(0xFFDB2777),
            onTap: () => _pickDate(
              current: _birthDate,
              firstDate: DateTime(1900),
              lastDate: _onlyDate(DateTime.now()),
              onPicked: (date) {
                setState(() => _birthDate = date);
                _recalculate();
              },
            ),
          ),
          const SizedBox(height: 10),
          _dateTile(
            title: 'احسب العمر في تاريخ',
            value: _formatDate(_targetDate),
            icon: Icons.event_available_rounded,
            color: const Color(0xFF2563EB),
            onTap: () => _pickDate(
              current: _targetDate,
              firstDate: DateTime(1900),
              lastDate: DateTime(2200),
              onPicked: (date) {
                setState(() => _targetDate = date);
                _recalculate();
              },
            ),
          ),
          const SizedBox(height: 10),
          SwitchListTile.adaptive(
            contentPadding: EdgeInsets.zero,
            title: const Text('وضع المقارنة بين تاريخين'),
            subtitle: const Text('فرق العمر بين تاريخ الميلاد وتاريخ آخر'),
            value: _compareMode,
            onChanged: (value) {
              setState(() => _compareMode = value);
            },
          ),
          if (_compareMode)
            _dateTile(
              title: 'التاريخ الثاني للمقارنة',
              value: _compareDate == null
                  ? 'لم يتم الاختيار'
                  : _formatDate(_compareDate!),
              icon: Icons.compare_arrows_rounded,
              color: const Color(0xFF059669),
              onTap: () => _pickDate(
                current: _compareDate,
                firstDate: DateTime(1900),
                lastDate: DateTime(2200),
                onPicked: (date) {
                  setState(() => _compareDate = date);
                },
              ),
            ),
        ],
      ),
    );
  }

  Widget _dateTile({
    required String title,
    required String value,
    required IconData icon,
    required Color color,
    required VoidCallback onTap,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: const Color(0xFFF8FAFC),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: color.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(icon, color: color),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    title,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    value,
                    style: const TextStyle(color: AppColors.textSecondary),
                  ),
                ],
              ),
            ),
            const Icon(Icons.chevron_right_rounded),
          ],
        ),
      ),
    );
  }

  Widget _mainAgeCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFDB2777), Color(0xFFF472B6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        children: [
          const Text(
            'عمرك الحالي',
            style: TextStyle(color: Colors.white70, fontSize: 16),
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _mainMetric('${_ageData!.years}', 'سنة'),
              const SizedBox(width: 10),
              _mainMetric('${_ageData!.months}', 'شهر'),
              const SizedBox(width: 10),
              _mainMetric('${_ageData!.days}', 'يوم'),
            ],
          ),
        ],
      ),
    );
  }

  Widget _mainMetric(String value, String label) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.2),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Text(
            value,
            style: const TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
          ),
          Text(label, style: const TextStyle(color: Colors.white70)),
        ],
      ),
    );
  }

  Widget _nextBirthdayCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(
          color: const Color(0xFFA855F7).withValues(alpha: 0.2),
        ),
      ),
      child: Row(
        children: [
          Container(
            width: 44,
            height: 44,
            decoration: BoxDecoration(
              color: const Color(0xFFA855F7).withValues(alpha: 0.12),
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.celebration_rounded,
              color: Color(0xFFA855F7),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'عيد الميلاد القادم',
                  style: TextStyle(fontWeight: FontWeight.w700),
                ),
                Text(
                  '${_nextBirthday!.daysLeft} يوم - ${_formatDate(_nextBirthday!.date)} (${_nextBirthday!.weekdayName})',
                  style: const TextStyle(color: AppColors.textSecondary),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _totalsGrid() {
    return GridView.count(
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      crossAxisCount: 2,
      childAspectRatio: 1.65,
      crossAxisSpacing: 10,
      mainAxisSpacing: 10,
      children: [
        _statCard(
          '${_ageData!.totalMonths}',
          'إجمالي الأشهر',
          Icons.calendar_month_rounded,
          const Color(0xFF2563EB),
        ),
        _statCard(
          '${_ageData!.totalWeeks}',
          'إجمالي الأسابيع',
          Icons.view_week_rounded,
          const Color(0xFF16A34A),
        ),
        _statCard(
          '${_ageData!.totalDays}',
          'إجمالي الأيام',
          Icons.today_rounded,
          const Color(0xFFEA580C),
        ),
        _statCard(
          '${_ageData!.totalHours}',
          'إجمالي الساعات',
          Icons.access_time_filled_rounded,
          const Color(0xFFDC2626),
        ),
      ],
    );
  }

  Widget _statCard(String value, String title, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: color, size: 20),
          const SizedBox(height: 6),
          Text(
            value,
            style: TextStyle(
              fontWeight: FontWeight.w800,
              fontSize: 18,
              color: color,
            ),
          ),
          Text(
            title,
            style: const TextStyle(
              fontSize: 12,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _zodiacCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'معلومات إضافية',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text('البرج الغربي: ${_westernZodiac(_birthDate!)}'),
          const SizedBox(height: 4),
          Text('البرج الصيني: ${_chineseZodiac(_birthDate!.year)}'),
          const SizedBox(height: 4),
          Text('إجمالي الدقائق: ${_ageData!.totalMinutes}'),
        ],
      ),
    );
  }

  Widget _compareCard(AgeBreakdown? comparisonData) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'فرق العمر بين تاريخين',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          if (_compareDate == null)
            const Text('اختر التاريخ الثاني لإظهار الفرق')
          else
            Text(
              '${comparisonData!.years} سنة ${comparisonData.months} شهر ${comparisonData.days} يوم',
              style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
            ),
        ],
      ),
    );
  }

  Widget _historyCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'آخر العمليات',
            style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
          ),
          const SizedBox(height: 8),
          ..._history.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${_formatDate(item.birthDate)} → ${_formatDate(item.targetDate)} : ${item.result}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class AgeBreakdown {
  final int years;
  final int months;
  final int days;
  final int totalMonths;
  final int totalWeeks;
  final int totalDays;
  final int totalHours;
  final int totalMinutes;

  const AgeBreakdown({
    required this.years,
    required this.months,
    required this.days,
    required this.totalMonths,
    required this.totalWeeks,
    required this.totalDays,
    required this.totalHours,
    required this.totalMinutes,
  });
}

class NextBirthdayInfo {
  final DateTime date;
  final int daysLeft;
  final String weekdayName;

  const NextBirthdayInfo({
    required this.date,
    required this.daysLeft,
    required this.weekdayName,
  });
}

class AgeSnapshot {
  final DateTime birthDate;
  final DateTime targetDate;
  final String result;
  final DateTime createdAt;

  const AgeSnapshot({
    required this.birthDate,
    required this.targetDate,
    required this.result,
    required this.createdAt,
  });
}
