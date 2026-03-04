import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:share_plus/share_plus.dart' show ShareParams, SharePlus;

import '../widgets/ad_banner_widget.dart';

class PercentageCalculatorScreen extends StatefulWidget {
  const PercentageCalculatorScreen({super.key});

  @override
  State<PercentageCalculatorScreen> createState() =>
      _PercentageCalculatorScreenState();
}

class _PercentageCalculatorScreenState
    extends State<PercentageCalculatorScreen> {
  int _selectedTab = 0;

  final _aController = TextEditingController();
  final _bController = TextEditingController();

  final _xController = TextEditingController();
  final _yController = TextEditingController();

  final _oldController = TextEditingController();
  final _newController = TextEditingController();

  final _priceController = TextEditingController();
  final _discount1Controller = TextEditingController();
  final _discount2Controller = TextEditingController();
  final _taxController = TextEditingController();

  final _costController = TextEditingController();
  final _sellController = TextEditingController();

  double _mainResult = 0;
  String _mainLabel = '';
  String _secondaryLine = '';

  final List<CalculationHistory> _history = [];

  final List<String> _tabs = [
    '٪ من رقم',
    'X من Y',
    'تغير %',
    'خصم متقدم',
    'الربح والهامش',
  ];

  @override
  void dispose() {
    _aController.dispose();
    _bController.dispose();
    _xController.dispose();
    _yController.dispose();
    _oldController.dispose();
    _newController.dispose();
    _priceController.dispose();
    _discount1Controller.dispose();
    _discount2Controller.dispose();
    _taxController.dispose();
    _costController.dispose();
    _sellController.dispose();
    super.dispose();
  }

  void _showError(String text) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(text),
        behavior: SnackBarBehavior.floating,
        backgroundColor: const Color(0xFFDC2626),
      ),
    );
  }

  void _setResult({
    required String title,
    required double value,
    required String secondary,
    required String expression,
  }) {
    setState(() {
      _mainLabel = title;
      _mainResult = value;
      _secondaryLine = secondary;
      _history.insert(
        0,
        CalculationHistory(
          title: title,
          expression: expression,
          result: value,
          secondary: secondary,
          date: DateTime.now(),
        ),
      );
      if (_history.length > 10) {
        _history.removeLast();
      }
    });
  }

  void _calcPercentOfNumber() {
    final number = double.tryParse(_aController.text.trim());
    final percent = double.tryParse(_bController.text.trim());
    if (number == null || percent == null) {
      _showError('أدخل أرقام صحيحة');
      return;
    }

    final value = (number * percent) / 100;
    _setResult(
      title: 'الناتج',
      value: value,
      secondary: '$percent% من $number = ${_fmt(value)}',
      expression: '$percent% × $number',
    );
  }

  void _calcXFromY() {
    final x = double.tryParse(_xController.text.trim());
    final y = double.tryParse(_yController.text.trim());
    if (x == null || y == null) {
      _showError('أدخل أرقام صحيحة');
      return;
    }
    if (y == 0) {
      _showError('لا يمكن القسمة على صفر');
      return;
    }

    final percent = (x / y) * 100;
    _setResult(
      title: 'النسبة',
      value: percent,
      secondary: '$x تمثل ${_fmt(percent)}% من $y',
      expression: '($x ÷ $y) × 100',
    );
  }

  void _calcPercentChange() {
    final oldValue = double.tryParse(_oldController.text.trim());
    final newValue = double.tryParse(_newController.text.trim());
    if (oldValue == null || newValue == null) {
      _showError('أدخل أرقام صحيحة');
      return;
    }
    if (oldValue == 0) {
      _showError('القيمة الأصلية لا يمكن أن تكون صفر');
      return;
    }

    final delta = newValue - oldValue;
    final percent = (delta / oldValue) * 100;
    final type = percent >= 0 ? 'زيادة' : 'نقصان';

    _setResult(
      title: 'نسبة التغير',
      value: percent,
      secondary: '$type ${_fmt(percent.abs())}% | فرق ${_fmt(delta)}',
      expression: '(الجديد - القديم) ÷ القديم × 100',
    );
  }

  void _calcAdvancedDiscount() {
    final price = double.tryParse(_priceController.text.trim());
    final d1 = double.tryParse(_discount1Controller.text.trim()) ?? 0;
    final d2 = double.tryParse(_discount2Controller.text.trim()) ?? 0;
    final tax = double.tryParse(_taxController.text.trim()) ?? 0;

    if (price == null) {
      _showError('أدخل السعر الأصلي');
      return;
    }
    if (d1 < 0 || d2 < 0 || tax < 0 || d1 > 100 || d2 > 100 || tax > 100) {
      _showError('النسب يجب أن تكون بين 0 و 100');
      return;
    }

    final afterD1 = price * (1 - d1 / 100);
    final afterD2 = afterD1 * (1 - d2 / 100);
    final finalPrice = afterD2 * (1 + tax / 100);
    final saved = price - afterD2;

    _setResult(
      title: 'السعر النهائي',
      value: finalPrice,
      secondary:
          'وفرت ${_fmt(saved)} قبل الضريبة | بعد الضريبة ${_fmt(finalPrice)}',
      expression: 'خصم $d1% ثم $d2% ثم ضريبة $tax%',
    );
  }

  void _calcProfitAndMargin() {
    final cost = double.tryParse(_costController.text.trim());
    final sell = double.tryParse(_sellController.text.trim());
    if (cost == null || sell == null) {
      _showError('أدخل التكلفة وسعر البيع');
      return;
    }
    if (cost <= 0 || sell <= 0) {
      _showError('القيم يجب أن تكون أكبر من صفر');
      return;
    }

    final profit = sell - cost;
    final margin = (profit / sell) * 100;
    final markup = (profit / cost) * 100;

    _setResult(
      title: 'صافي الربح',
      value: profit,
      secondary: 'Margin ${_fmt(margin)}% | Markup ${_fmt(markup)}%',
      expression: 'ربح = بيع - تكلفة',
    );
  }

  String _fmt(double value) {
    String s = value.toStringAsFixed(4);
    s = s.replaceAll(RegExp(r'0*$'), '');
    s = s.replaceAll(RegExp(r'\.$'), '');
    return s;
  }

  Future<void> _copyResult() async {
    if (_mainLabel.isEmpty) return;
    final text = '$_mainLabel: ${_fmt(_mainResult)}\n$_secondaryLine';
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ النتيجة'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  Future<void> _shareResult() async {
    if (_mainLabel.isEmpty) return;
    await SharePlus.instance.share(
      ShareParams(text: '$_mainLabel: ${_fmt(_mainResult)}\n$_secondaryLine'),
    );
  }

  Widget _input(
    String label,
    TextEditingController c,
    IconData icon, {
    String suffix = '',
  }) {
    return TextField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(
        labelText: label,
        prefixIcon: Icon(icon),
        suffixText: suffix.isEmpty ? null : suffix,
        filled: true,
        fillColor: const Color(0xFFF8FAFC),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide.none,
        ),
      ),
    );
  }

  Widget _quickPercents() {
    const values = ['5', '10', '15', '20', '25', '50'];
    return Wrap(
      spacing: 8,
      runSpacing: 8,
      children: values
          .map(
            (v) => OutlinedButton(
              onPressed: () {
                _bController.text = v;
                _discount1Controller.text = v;
                _calcPercentOfNumber();
              },
              child: Text('$v%'),
            ),
          )
          .toList(),
    );
  }

  Widget _resultCard() {
    if (_mainLabel.isEmpty) return const SizedBox.shrink();

    final progress = (_mainResult.abs() / 100).clamp(0.0, 1.0);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0EA5E9), Color(0xFF2563EB)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            _mainLabel,
            style: const TextStyle(color: Colors.white70, fontSize: 14),
          ),
          const SizedBox(height: 4),
          Text(
            _fmt(_mainResult),
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 4),
          Text(_secondaryLine, style: const TextStyle(color: Colors.white)),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(999),
            child: LinearProgressIndicator(
              value: progress,
              minHeight: 8,
              backgroundColor: Colors.white.withValues(alpha: 0.28),
              valueColor: const AlwaysStoppedAnimation<Color>(Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              OutlinedButton.icon(
                onPressed: _copyResult,
                icon: const Icon(Icons.copy_rounded),
                label: const Text('نسخ'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              ),
              const SizedBox(width: 8),
              OutlinedButton.icon(
                onPressed: _shareResult,
                icon: const Icon(Icons.share_rounded),
                label: const Text('مشاركة'),
                style: OutlinedButton.styleFrom(foregroundColor: Colors.white),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _modeContent() {
    switch (_selectedTab) {
      case 0:
        return Column(
          children: [
            _input('الرقم', _aController, Icons.numbers_rounded),
            const SizedBox(height: 10),
            _input('النسبة', _bController, Icons.percent_rounded, suffix: '%'),
            const SizedBox(height: 10),
            _quickPercents(),
            const SizedBox(height: 10),
            _actionButton('احسب', _calcPercentOfNumber),
          ],
        );
      case 1:
        return Column(
          children: [
            _input('X', _xController, Icons.looks_one_rounded),
            const SizedBox(height: 10),
            _input('Y', _yController, Icons.looks_two_rounded),
            const SizedBox(height: 10),
            _actionButton('احسب النسبة', _calcXFromY),
          ],
        );
      case 2:
        return Column(
          children: [
            _input('القيمة القديمة', _oldController, Icons.history_rounded),
            const SizedBox(height: 10),
            _input('القيمة الجديدة', _newController, Icons.update_rounded),
            const SizedBox(height: 10),
            _actionButton('احسب التغير', _calcPercentChange),
          ],
        );
      case 3:
        return Column(
          children: [
            _input('السعر الأصلي', _priceController, Icons.sell_rounded),
            const SizedBox(height: 10),
            _input(
              'خصم أول',
              _discount1Controller,
              Icons.percent_rounded,
              suffix: '%',
            ),
            const SizedBox(height: 10),
            _input(
              'خصم ثاني (اختياري)',
              _discount2Controller,
              Icons.percent_rounded,
              suffix: '%',
            ),
            const SizedBox(height: 10),
            _input(
              'ضريبة (اختياري)',
              _taxController,
              Icons.receipt_long_rounded,
              suffix: '%',
            ),
            const SizedBox(height: 10),
            _actionButton('احسب السعر النهائي', _calcAdvancedDiscount),
          ],
        );
      default:
        return Column(
          children: [
            _input('سعر التكلفة', _costController, Icons.price_check_rounded),
            const SizedBox(height: 10),
            _input('سعر البيع', _sellController, Icons.point_of_sale_rounded),
            const SizedBox(height: 10),
            _actionButton('احسب الربح والهامش', _calcProfitAndMargin),
          ],
        );
    }
  }

  Widget _actionButton(String title, VoidCallback onTap) {
    return SizedBox(
      width: double.infinity,
      child: ElevatedButton.icon(
        onPressed: onTap,
        icon: const Icon(Icons.calculate_rounded),
        label: Text(title),
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF0EA5E9),
          foregroundColor: Colors.white,
          padding: const EdgeInsets.symmetric(vertical: 14),
        ),
      ),
    );
  }

  Widget _historyCard() {
    if (_history.isEmpty) return const SizedBox.shrink();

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
          Row(
            children: [
              const Text(
                'سجل العمليات',
                style: TextStyle(fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              TextButton(
                onPressed: () => setState(_history.clear),
                child: const Text('مسح'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ..._history.map(
            (item) => ListTile(
              contentPadding: EdgeInsets.zero,
              dense: true,
              title: Text(item.title),
              subtitle: Text('${item.expression}\n${item.secondary}'),
              trailing: Text(
                '${item.date.hour}:${item.date.minute.toString().padLeft(2, '0')}',
              ),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text(
          'Percentage Calculator',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: const Color(0xFF0EA5E9),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: () {
              setState(() {
                _mainLabel = '';
                _mainResult = 0;
                _secondaryLine = '';
              });
            },
            icon: const Icon(Icons.refresh_rounded),
          ),
        ],
      ),
      body: Column(
        children: [
          Container(
            color: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              child: Row(
                children: _tabs.asMap().entries.map((entry) {
                  final idx = entry.key;
                  final tab = entry.value;
                  final selected = idx == _selectedTab;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: ChoiceChip(
                      label: Text(tab),
                      selected: selected,
                      onSelected: (_) => setState(() => _selectedTab = idx),
                    ),
                  );
                }).toList(),
              ),
            ),
          ),
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  Container(
                    width: double.infinity,
                    padding: const EdgeInsets.all(14),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: _modeContent(),
                  ),
                  const SizedBox(height: 12),
                  _resultCard(),
                  if (_history.isNotEmpty) const SizedBox(height: 12),
                  _historyCard(),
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
}

class CalculationHistory {
  final String title;
  final String expression;
  final double result;
  final String secondary;
  final DateTime date;

  const CalculationHistory({
    required this.title,
    required this.expression,
    required this.result,
    required this.secondary,
    required this.date,
  });
}
