import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class IdealWeightScreen extends StatefulWidget {
  const IdealWeightScreen({super.key});

  @override
  State<IdealWeightScreen> createState() => _IdealWeightScreenState();
}

enum BodyFrame { small, medium, large }

class _IdealWeightScreenState extends State<IdealWeightScreen> {
  final TextEditingController _heightController = TextEditingController();
  final TextEditingController _weightController = TextEditingController();
  final TextEditingController _ageController = TextEditingController();

  String _gender = 'male';
  BodyFrame _bodyFrame = BodyFrame.medium;

  bool _isCalculated = false;
  String _statusLabel = '';

  double _weightKg = 0;
  double _bmi = 0;
  double _rangeMin = 0;
  double _rangeMax = 0;
  double _targetWeight = 0;
  double _differenceToTarget = 0;

  List<FormulaResult> _formulaResults = const [];
  final List<HistoryItem> _history = [];

  @override
  void dispose() {
    _heightController.dispose();
    _weightController.dispose();
    _ageController.dispose();
    super.dispose();
  }

  void _calculate() {
    final height = double.tryParse(_heightController.text.trim());
    final weight = double.tryParse(_weightController.text.trim());
    final ageText = _ageController.text.trim();
    final age = ageText.isEmpty ? null : int.tryParse(ageText);

    if (height == null || weight == null) {
      _showError('يرجى إدخال الطول والوزن بشكل صحيح');
      return;
    }
    if (height < 120 || height > 230) {
      _showError('الطول يجب أن يكون بين 120 و 230 سم');
      return;
    }
    if (weight < 25 || weight > 300) {
      _showError('الوزن يجب أن يكون بين 25 و 300 كجم');
      return;
    }
    if (age != null && (age < 5 || age > 100)) {
      _showError('العمر يجب أن يكون بين 5 و 100 سنة');
      return;
    }

    final hMeter = height / 100;
    final bmi = weight / (hMeter * hMeter);

    final frameFactor = switch (_bodyFrame) {
      BodyFrame.small => 0.95,
      BodyFrame.medium => 1.0,
      BodyFrame.large => 1.05,
    };

    final rangeMin = (18.5 * hMeter * hMeter) * frameFactor;
    final rangeMax = (24.9 * hMeter * hMeter) * frameFactor;

    final devine = _gender == 'male'
        ? 50 + 0.9 * (height - 152)
        : 45.5 + 0.9 * (height - 152);
    final robinson = _gender == 'male'
        ? 52 + 0.75 * (height - 152.4)
        : 49 + 0.67 * (height - 152.4);
    final miller = _gender == 'male'
        ? 56.2 + 0.56 * (height - 152.4)
        : 53.1 + 0.54 * (height - 152.4);
    final hamwi = _gender == 'male'
        ? 48 + 1.1 * (height - 152.4)
        : 45.5 + 0.9 * (height - 152.4);

    final formulas = [
      FormulaResult(name: 'Devine', value: devine * frameFactor),
      FormulaResult(name: 'Robinson', value: robinson * frameFactor),
      FormulaResult(name: 'Miller', value: miller * frameFactor),
      FormulaResult(name: 'Hamwi', value: hamwi * frameFactor),
    ];

    final avg =
        formulas.map((e) => e.value).reduce((a, b) => a + b) / formulas.length;
    final target = avg.clamp(rangeMin, rangeMax);

    final status = _statusForWeight(weight, rangeMin, rangeMax);

    setState(() {
      _weightKg = weight;
      _bmi = bmi;
      _rangeMin = rangeMin;
      _rangeMax = rangeMax;
      _targetWeight = target;
      _differenceToTarget = weight - target;
      _formulaResults = formulas;
      _statusLabel = status;
      _isCalculated = true;
    });

    _addHistory();
    FocusScope.of(context).unfocus();
  }

  void _addHistory() {
    final item = HistoryItem(
      date: DateTime.now(),
      bmi: _bmi,
      targetWeight: _targetWeight,
      currentWeight: _weightKg,
      status: _statusLabel,
    );

    _history.insert(0, item);
    if (_history.length > 5) {
      _history.removeLast();
    }
  }

  String _statusForWeight(double weight, double minRange, double maxRange) {
    if (weight < minRange) return 'أقل من النطاق الصحي';
    if (weight > maxRange) return 'أعلى من النطاق الصحي';
    return 'ضمن النطاق الصحي';
  }

  Color _statusColor() {
    if (_statusLabel.contains('أقل')) return const Color(0xFF2563EB);
    if (_statusLabel.contains('أعلى')) return const Color(0xFFEA580C);
    return const Color(0xFF16A34A);
  }

  List<String> _tipsForStatus() {
    if (_statusLabel.contains('أقل')) {
      return const [
        'زد السعرات اليومية تدريجيا من مصادر صحية.',
        'ارفع البروتين وتمارين المقاومة 3 مرات أسبوعيا.',
        'قسم الوجبات إلى 4-6 وجبات صغيرة.',
      ];
    }
    if (_statusLabel.contains('أعلى')) {
      return const [
        'اعمل عجز سعرات بسيط ومستمر.',
        'امش 7000-10000 خطوة يوميا.',
        'زد البروتين وقلل السكريات السريعة.',
      ];
    }
    return const [
      'حافظ على نفس السعرات التقريبية الحالية.',
      'استمر على نشاط بدني منتظم.',
      'تابع الوزن مرة أسبوعيا فقط.',
    ];
  }

  String _timeToGoalText() {
    final delta = _differenceToTarget.abs();
    if (delta < 0.1) {
      return 'أنت على الهدف حاليا';
    }

    final fastWeeks = delta / 0.75;
    final slowWeeks = delta / 0.25;
    return '${fastWeeks.ceil()} - ${slowWeeks.ceil()} أسبوع بمعدل آمن (0.25-0.75 كجم/أسبوع)';
  }

  void _copyResult() {
    if (!_isCalculated) return;
    final text =
        'الوزن المثالي المستهدف: ${_targetWeight.toStringAsFixed(1)} كجم\n'
        'النطاق الصحي: ${_rangeMin.toStringAsFixed(1)} - ${_rangeMax.toStringAsFixed(1)} كجم\n'
        'الوزن الحالي: ${_weightKg.toStringAsFixed(1)} كجم\n'
        'الحالة: $_statusLabel';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ النتيجة'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _reset() {
    setState(() {
      _heightController.clear();
      _weightController.clear();
      _ageController.clear();
      _gender = 'male';
      _bodyFrame = BodyFrame.medium;
      _isCalculated = false;
      _statusLabel = '';
      _weightKg = 0;
      _bmi = 0;
      _rangeMin = 0;
      _rangeMax = 0;
      _targetWeight = 0;
      _differenceToTarget = 0;
      _formulaResults = const [];
    });
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text(
          'Ideal Weight',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0EA5E9),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _copyResult,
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
                  _inputCard(),
                  if (_isCalculated) const SizedBox(height: 12),
                  if (_isCalculated) _resultOverviewCard(),
                  if (_isCalculated) const SizedBox(height: 12),
                  if (_isCalculated) _formulaCard(),
                  if (_isCalculated) const SizedBox(height: 12),
                  if (_isCalculated) _goalPlanCard(),
                  if (_isCalculated) const SizedBox(height: 12),
                  if (_isCalculated) _tipsCard(),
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

  Widget _inputCard() {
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
            'بياناتك',
            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          TextField(
            controller: _heightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'الطول (سم)',
              prefixIcon: Icon(Icons.height_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _weightController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            decoration: const InputDecoration(
              labelText: 'الوزن الحالي (كجم)',
              prefixIcon: Icon(Icons.monitor_weight_rounded),
            ),
          ),
          const SizedBox(height: 10),
          TextField(
            controller: _ageController,
            keyboardType: TextInputType.number,
            decoration: const InputDecoration(
              labelText: 'العمر (اختياري)',
              prefixIcon: Icon(Icons.cake_rounded),
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: SegmentedButton<String>(
                  segments: const [
                    ButtonSegment(value: 'male', label: Text('ذكر')),
                    ButtonSegment(value: 'female', label: Text('أنثى')),
                  ],
                  selected: {_gender},
                  onSelectionChanged: (selection) {
                    setState(() => _gender = selection.first);
                  },
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          SegmentedButton<BodyFrame>(
            segments: const [
              ButtonSegment(value: BodyFrame.small, label: Text('بنية صغيرة')),
              ButtonSegment(
                value: BodyFrame.medium,
                label: Text('بنية متوسطة'),
              ),
              ButtonSegment(value: BodyFrame.large, label: Text('بنية كبيرة')),
            ],
            selected: {_bodyFrame},
            onSelectionChanged: (selection) {
              setState(() => _bodyFrame = selection.first);
            },
          ),
          const SizedBox(height: 14),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _calculate,
                  icon: const Icon(Icons.calculate_rounded),
                  label: const Text('احسب الآن'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF0EA5E9),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 14),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              OutlinedButton(onPressed: _reset, child: const Text('إعادة')),
            ],
          ),
        ],
      ),
    );
  }

  Widget _resultOverviewCard() {
    final color = _statusColor();
    final progress = ((_weightKg - _rangeMin) / max(1, (_rangeMax - _rangeMin)))
        .clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [color, color.withValues(alpha: 0.75)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _statusLabel,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 18,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'الوزن المستهدف: ${_targetWeight.toStringAsFixed(1)} كجم',
            style: const TextStyle(color: Colors.white),
          ),
          Text(
            'النطاق الصحي: ${_rangeMin.toStringAsFixed(1)} - ${_rangeMax.toStringAsFixed(1)} كجم',
            style: const TextStyle(color: Colors.white),
          ),
          Text(
            'BMI الحالي: ${_bmi.toStringAsFixed(1)}',
            style: const TextStyle(color: Colors.white),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 10,
              backgroundColor: Colors.white.withValues(alpha: 0.28),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
        ],
      ),
    );
  }

  Widget _formulaCard() {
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
            'المعادلات الطبية',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ..._formulaResults.map(
            (item) => Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFF8FAFC),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Text(
                    item.name,
                    style: const TextStyle(fontWeight: FontWeight.w700),
                  ),
                  const Spacer(),
                  Text('${item.value.toStringAsFixed(1)} كجم'),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _goalPlanCard() {
    final delta = _differenceToTarget;
    final direction = delta > 0 ? 'إنقاص' : 'زيادة';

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
            'خطة الوصول للهدف',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Text(
            'الفرق عن الهدف: ${delta.abs().toStringAsFixed(1)} كجم (${delta.abs() < 0.1 ? 'مستقر' : direction})',
          ),
          const SizedBox(height: 4),
          Text(
            _timeToGoalText(),
            style: const TextStyle(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _tipsCard() {
    final tips = _tipsForStatus();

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
            'توصيات ذكية',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ...tips.map(
            (tip) => Padding(
              padding: const EdgeInsets.only(bottom: 6),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('• '),
                  Expanded(child: Text(tip)),
                ],
              ),
            ),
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
            'آخر النتائج',
            style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          ..._history.map(
            (item) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Text(
                '${item.currentWeight.toStringAsFixed(1)} كجم → هدف ${item.targetWeight.toStringAsFixed(1)} كجم | ${item.status} | BMI ${item.bmi.toStringAsFixed(1)}',
                style: const TextStyle(color: AppColors.textSecondary),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class FormulaResult {
  final String name;
  final double value;

  const FormulaResult({required this.name, required this.value});
}

class HistoryItem {
  final DateTime date;
  final double bmi;
  final double targetWeight;
  final double currentWeight;
  final String status;

  const HistoryItem({
    required this.date,
    required this.bmi,
    required this.targetWeight,
    required this.currentWeight,
    required this.status,
  });
}
