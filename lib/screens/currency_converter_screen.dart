import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class CurrencyConverterScreen extends StatefulWidget {
  const CurrencyConverterScreen({super.key});

  @override
  State<CurrencyConverterScreen> createState() =>
      _CurrencyConverterScreenState();
}

class _CurrencyConverterScreenState extends State<CurrencyConverterScreen> {
  static const _kCachedBase = 'currency_cached_base';
  static const _kCachedRates = 'currency_cached_rates';
  static const _kCachedAt = 'currency_cached_at';

  final TextEditingController _amountController = TextEditingController(
    text: '1',
  );

  final Dio _dio = Dio(
    BaseOptions(
      connectTimeout: const Duration(seconds: 10),
      receiveTimeout: const Duration(seconds: 10),
    ),
  );

  final List<_CurrencyItem> _currencies = const [
    _CurrencyItem('USD', 'دولار أمريكي'),
    _CurrencyItem('EUR', 'يورو'),
    _CurrencyItem('GBP', 'جنيه إسترليني'),
    _CurrencyItem('JPY', 'ين ياباني'),
    _CurrencyItem('CHF', 'فرنك سويسري'),
    _CurrencyItem('CAD', 'دولار كندي'),
    _CurrencyItem('AUD', 'دولار أسترالي'),
    _CurrencyItem('NZD', 'دولار نيوزيلندي'),
    _CurrencyItem('CNY', 'يوان صيني'),
    _CurrencyItem('HKD', 'دولار هونغ كونغ'),
    _CurrencyItem('SGD', 'دولار سنغافوري'),
    _CurrencyItem('INR', 'روبية هندية'),
    _CurrencyItem('PKR', 'روبية باكستانية'),
    _CurrencyItem('BDT', 'تاكا بنغلاديشية'),
    _CurrencyItem('KRW', 'وون كوري جنوبي'),
    _CurrencyItem('RUB', 'روبل روسي'),
    _CurrencyItem('TRY', 'ليرة تركية'),
    _CurrencyItem('ZAR', 'راند جنوب أفريقي'),
    _CurrencyItem('SAR', 'ريال سعودي'),
    _CurrencyItem('AED', 'درهم إماراتي'),
    _CurrencyItem('QAR', 'ريال قطري'),
    _CurrencyItem('KWD', 'دينار كويتي'),
    _CurrencyItem('BHD', 'دينار بحريني'),
    _CurrencyItem('OMR', 'ريال عماني'),
    _CurrencyItem('JOD', 'دينار أردني'),
    _CurrencyItem('ILS', 'شيكل إسرائيلي'),
    _CurrencyItem('EGP', 'جنيه مصري'),
    _CurrencyItem('IQD', 'دينار عراقي'),
    _CurrencyItem('MAD', 'درهم مغربي'),
    _CurrencyItem('TND', 'دينار تونسي'),
    _CurrencyItem('DZD', 'دينار جزائري'),
    _CurrencyItem('LYD', 'دينار ليبي'),
    _CurrencyItem('SYP', 'ليرة سورية'),
    _CurrencyItem('LBP', 'ليرة لبنانية'),
  ];

  String _from = 'USD';
  String _to = 'SAR';

  bool _loading = false;
  bool _fromCache = false;
  String? _error;

  DateTime? _lastUpdated;
  double _result = 0;
  double _rate = 0;

  Map<String, double> _rates = {};

  @override
  void initState() {
    super.initState();
    _loadRates();
  }

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  Future<void> _loadRates() async {
    setState(() {
      _loading = true;
      _error = null;
    });

    try {
      final response = await _dio.get(
        'https://open.er-api.com/v6/latest/$_from',
      );

      final data = response.data;
      if (data is! Map || data['rates'] is! Map) {
        throw Exception('Invalid rates response');
      }

      final ratesRaw = (data['rates'] as Map).cast<String, dynamic>();
      final parsed = <String, double>{};
      ratesRaw.forEach((key, value) {
        if (value is num) {
          parsed[key] = value.toDouble();
        }
      });

      if (parsed.isEmpty) {
        throw Exception('Empty rates');
      }

      _rates = parsed;
      _fromCache = false;
      _lastUpdated = DateTime.now();
      await _cacheRates();
      _recalculate();
    } catch (_) {
      final loaded = await _loadCachedRates();
      if (!loaded) {
        _error = 'تعذر جلب أسعار الصرف. تحقق من الاتصال بالإنترنت.';
      }
    } finally {
      if (mounted) {
        setState(() => _loading = false);
      }
    }
  }

  Future<void> _cacheRates() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_kCachedBase, _from);
    await prefs.setString(_kCachedRates, jsonEncode(_rates));
    await prefs.setString(_kCachedAt, DateTime.now().toIso8601String());
  }

  Future<bool> _loadCachedRates() async {
    final prefs = await SharedPreferences.getInstance();
    final cachedBase = prefs.getString(_kCachedBase);
    final ratesJson = prefs.getString(_kCachedRates);
    final cachedAt = prefs.getString(_kCachedAt);

    if (cachedBase == null || ratesJson == null || cachedBase != _from) {
      return false;
    }

    try {
      final decoded = jsonDecode(ratesJson);
      if (decoded is! Map) return false;

      final parsed = <String, double>{};
      decoded.forEach((key, value) {
        if (key is String && value is num) {
          parsed[key] = value.toDouble();
        }
      });

      if (parsed.isEmpty) return false;

      _rates = parsed;
      _fromCache = true;
      _lastUpdated = cachedAt == null ? null : DateTime.tryParse(cachedAt);
      _recalculate();
      return true;
    } catch (_) {
      return false;
    }
  }

  void _recalculate() {
    final amount = double.tryParse(_amountController.text.trim()) ?? 0;
    final targetRate = _rates[_to];

    if (targetRate == null) {
      setState(() {
        _rate = 0;
        _result = 0;
      });
      return;
    }

    setState(() {
      _rate = targetRate;
      _result = amount * targetRate;
    });
  }

  void _swapCurrencies() {
    setState(() {
      final oldFrom = _from;
      _from = _to;
      _to = oldFrom;
    });
    _loadRates();
  }

  String _formatUpdateTime() {
    final date = _lastUpdated;
    if (date == null) return '-';
    final h = date.hour.toString().padLeft(2, '0');
    final m = date.minute.toString().padLeft(2, '0');
    return '$h:$m';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('تحويل العملات'),
        backgroundColor: AppColors.brandDark,
        foregroundColor: Colors.white,
      ),
      body: Column(
        children: [
          Expanded(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(16),
              child: Column(
                children: [
                  _buildHeaderCard(),
                  const SizedBox(height: 14),
                  _buildFromToCard(),
                  const SizedBox(height: 14),
                  _buildAmountCard(),
                  const SizedBox(height: 14),
                  _buildResultCard(),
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

  Widget _buildHeaderCard() {
    final statusText = _loading
        ? 'جاري تحديث الأسعار...'
        : (_fromCache ? 'تم استخدام آخر أسعار محفوظة' : 'أسعار مباشرة');

    final statusColor = _loading
        ? Colors.blue
        : (_fromCache ? Colors.orange : Colors.green);

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.currency_exchange, color: AppColors.secondary),
              const SizedBox(width: 8),
              const Text(
                'محول العملات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
              ),
              const Spacer(),
              IconButton(
                onPressed: _loading ? null : _loadRates,
                icon: const Icon(Icons.refresh_rounded),
                tooltip: 'تحديث',
              ),
            ],
          ),
          const SizedBox(height: 6),
          Text(
            '$statusText • آخر تحديث: ${_formatUpdateTime()}',
            style: TextStyle(
              color: statusColor,
              fontWeight: FontWeight.w600,
              fontSize: 12,
            ),
          ),
          if (_error != null) ...[
            const SizedBox(height: 8),
            Text(
              _error!,
              style: const TextStyle(color: Colors.red, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildFromToCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(14),
      ),
      child: Column(
        children: [
          _currencyDropdown(
            label: 'من',
            value: _from,
            onChanged: (value) {
              if (value == null || value == _from) return;
              setState(() => _from = value);
              _loadRates();
            },
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(child: Divider(color: Colors.grey.shade300)),
              const SizedBox(width: 8),
              ElevatedButton(
                onPressed: _loading ? null : _swapCurrencies,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.brandDark,
                  shape: const CircleBorder(),
                  padding: const EdgeInsets.all(10),
                ),
                child: const Icon(Icons.swap_vert, color: Colors.white),
              ),
              const SizedBox(width: 8),
              Expanded(child: Divider(color: Colors.grey.shade300)),
            ],
          ),
          const SizedBox(height: 10),
          _currencyDropdown(
            label: 'إلى',
            value: _to,
            onChanged: (value) {
              if (value == null) return;
              setState(() => _to = value);
              _recalculate();
            },
          ),
        ],
      ),
    );
  }

  Widget _currencyDropdown({
    required String label,
    required String value,
    required ValueChanged<String?> onChanged,
  }) {
    return DropdownButtonFormField<String>(
      initialValue: value,
      decoration: InputDecoration(labelText: label),
      isExpanded: true,
      items: _currencies
          .map(
            (c) => DropdownMenuItem<String>(
              value: c.code,
              child: Text('${c.code} - ${c.name}'),
            ),
          )
          .toList(),
      onChanged: onChanged,
    );
  }

  Widget _buildAmountCard() {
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
            'المبلغ',
            style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _amountController,
            keyboardType: const TextInputType.numberWithOptions(decimal: true),
            onChanged: (_) => _recalculate(),
            decoration: InputDecoration(
              hintText: 'أدخل المبلغ',
              prefixIcon: const Icon(Icons.attach_money_rounded),
              suffixText: _from,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.primaryGradient,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'النتيجة',
            style: TextStyle(
              color: Colors.white,
              fontSize: 14,
              fontWeight: FontWeight.w700,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${_result.toStringAsFixed(3)} $_to',
            style: const TextStyle(
              color: Colors.white,
              fontSize: 30,
              height: 1,
              fontWeight: FontWeight.w800,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '1 $_from = ${_rate.toStringAsFixed(5)} $_to',
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.w600,
            ),
          ),
        ],
      ),
    );
  }
}

class _CurrencyItem {
  final String code;
  final String name;

  const _CurrencyItem(this.code, this.name);
}
