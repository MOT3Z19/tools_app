import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class ConverterScreen extends StatefulWidget {
  const ConverterScreen({super.key});

  @override
  State<ConverterScreen> createState() => _ConverterScreenState();
}

class _ConverterScreenState extends State<ConverterScreen> {
  String selectedCategory = 'الطول';
  String fromUnit = 'متر';
  String toUnit = 'كيلومتر';
  final TextEditingController inputController = TextEditingController(
    text: '1',
  );
  final TextEditingController _searchController = TextEditingController();

  String result = '0';
  String _searchQuery = '';
  String _lastHistoryKey = '';

  final List<ConversionRecord> _history = [];
  final List<FavoritePair> _favorites = [];

  final Map<String, Map<String, dynamic>> conversions = {
    'الطول': {
      'units': {
        'متر': 1.0,
        'كيلومتر': 0.001,
        'سنتيمتر': 100.0,
        'ميليمتر': 1000.0,
        'ميل': 0.000621371,
        'قدم': 3.28084,
        'بوصة': 39.3701,
        'ياردة': 1.09361,
      },
    },
    'الوزن': {
      'units': {
        'كيلوجرام': 1.0,
        'جرام': 1000.0,
        'ميليجرام': 1000000.0,
        'طن': 0.001,
        'رطل': 2.20462,
        'أونصة': 35.274,
      },
    },
    'الحرارة': {
      'special': true,
      'units': {'مئوية': 1.0, 'فهرنهايت': 1.0, 'كلفن': 1.0},
    },
    'المساحة': {
      'units': {
        'متر مربع': 1.0,
        'كيلومتر مربع': 0.000001,
        'سنتيمتر مربع': 10000.0,
        'هكتار': 0.0001,
        'فدان': 0.000247105,
        'ميل مربع': 3.861e-7,
        'قدم مربع': 10.7639,
      },
    },
    'الحجم': {
      'units': {
        'لتر': 1.0,
        'مليلتر': 1000.0,
        'متر مكعب': 0.001,
        'جالون أمريكي': 0.264172,
        'جالون بريطاني': 0.219969,
        'أونصة سائلة': 33.814,
      },
    },
    'السرعة': {
      'units': {
        'متر/ثانية': 1.0,
        'كيلومتر/ساعة': 3.6,
        'ميل/ساعة': 2.23694,
        'قدم/ثانية': 3.28084,
        'عقدة': 1.94384,
      },
    },
    'الوقت': {
      'units': {
        'ثانية': 1.0,
        'دقيقة': 0.0166667,
        'ساعة': 0.000277778,
        'يوم': 0.0000115741,
        'أسبوع': 0.00000165344,
        'شهر': 3.8052e-7,
        'سنة': 3.171e-8,
      },
    },
    'البيانات': {
      'units': {
        'بايت': 1.0,
        'كيلوبايت': 0.001,
        'ميجابايت': 0.000001,
        'جيجابايت': 1e-9,
        'تيرابايت': 1e-12,
        'بت': 8.0,
        'كيلوبت': 0.008,
        'ميجابت': 0.000008,
      },
    },
    'الضغط': {
      'units': {
        'باسكال': 1.0,
        'كيلوباسكال': 0.001,
        'بار': 0.00001,
        'ضغط جوي': 0.00000986923,
        'رطل/بوصة مربعة': 0.000145038,
        'ميليمتر زئبق': 0.00750062,
      },
    },
    'الطاقة': {
      'units': {
        'جول': 1.0,
        'كيلوجول': 0.001,
        'سعرة حرارية': 0.239006,
        'كيلو سعرة': 0.000239006,
        'واط ساعة': 0.000277778,
        'كيلو واط ساعة': 2.778e-7,
      },
    },
    'القوة': {
      'units': {
        'نيوتن': 1.0,
        'كيلو نيوتن': 0.001,
        'رطل قوة': 0.224809,
        'داين': 100000.0,
      },
    },
  };

  @override
  void initState() {
    super.initState();
    _convert();
  }

  @override
  void dispose() {
    inputController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  List<String> get _filteredCategories {
    if (_searchQuery.trim().isEmpty) {
      return conversions.keys.toList();
    }
    final q = _searchQuery.trim().toLowerCase();
    return conversions.keys
        .where((item) => item.toLowerCase().contains(q))
        .toList();
  }

  bool _isFavoriteActivePair() {
    return _favorites.any(
      (item) =>
          item.category == selectedCategory &&
          item.fromUnit == fromUnit &&
          item.toUnit == toUnit,
    );
  }

  void _toggleFavoritePair() {
    final existingIndex = _favorites.indexWhere(
      (item) =>
          item.category == selectedCategory &&
          item.fromUnit == fromUnit &&
          item.toUnit == toUnit,
    );

    setState(() {
      if (existingIndex >= 0) {
        _favorites.removeAt(existingIndex);
      } else {
        _favorites.insert(
          0,
          FavoritePair(
            category: selectedCategory,
            fromUnit: fromUnit,
            toUnit: toUnit,
          ),
        );
      }
    });
  }

  void _applyFavorite(FavoritePair pair) {
    final units = conversions[pair.category]!['units'] as Map<String, double>;
    if (!units.containsKey(pair.fromUnit) || !units.containsKey(pair.toUnit)) {
      return;
    }

    setState(() {
      selectedCategory = pair.category;
      fromUnit = pair.fromUnit;
      toUnit = pair.toUnit;
      _convert();
    });
  }

  void _swapUnits() {
    setState(() {
      final temp = fromUnit;
      fromUnit = toUnit;
      toUnit = temp;
      _convert();
    });
  }

  void _copyResult() {
    final input = inputController.text.trim();
    final text = '$input $fromUnit = $result $toUnit';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ النتيجة'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  void _clearAll() {
    setState(() {
      inputController.text = '1';
      result = '0';
      _history.clear();
      _lastHistoryKey = '';
      _convert();
    });
  }

  void _addToHistory(double input, double output) {
    final key =
        '$selectedCategory|$fromUnit|$toUnit|${input.toStringAsFixed(8)}|${output.toStringAsFixed(8)}';
    if (_lastHistoryKey == key) {
      return;
    }

    _lastHistoryKey = key;
    _history.insert(
      0,
      ConversionRecord(
        category: selectedCategory,
        fromUnit: fromUnit,
        toUnit: toUnit,
        input: input,
        output: output,
        createdAt: DateTime.now(),
      ),
    );

    if (_history.length > 8) {
      _history.removeLast();
    }
  }

  void _convert() {
    final input = double.tryParse(inputController.text.trim());
    if (input == null) {
      setState(() => result = '0');
      return;
    }

    double convertedValue;

    if (conversions[selectedCategory]!['special'] == true) {
      convertedValue = _convertTemperature(input, fromUnit, toUnit);
    } else {
      final units =
          conversions[selectedCategory]!['units'] as Map<String, double>;
      final fromFactor = units[fromUnit]!;
      final toFactor = units[toUnit]!;
      convertedValue = input * (toFactor / fromFactor);
    }

    setState(() {
      result = _formatNumber(convertedValue);
      _addToHistory(input, convertedValue);
    });
  }

  double _convertTemperature(double value, String from, String to) {
    double celsius;
    if (from == 'مئوية') {
      celsius = value;
    } else if (from == 'فهرنهايت') {
      celsius = (value - 32) * 5 / 9;
    } else {
      celsius = value - 273.15;
    }

    if (to == 'مئوية') {
      return celsius;
    }
    if (to == 'فهرنهايت') {
      return celsius * 9 / 5 + 32;
    }
    return celsius + 273.15;
  }

  String _formatNumber(double number) {
    if (number.abs() < 0.000001 && number != 0) {
      return number.toStringAsExponential(6);
    }
    if (number.abs() > 1000000) {
      return number.toStringAsExponential(6);
    }
    var str = number.toStringAsFixed(8);
    str = str.replaceAll(RegExp(r'0*$'), '');
    str = str.replaceAll(RegExp(r'\.$'), '');
    return str;
  }

  @override
  Widget build(BuildContext context) {
    final units =
        conversions[selectedCategory]!['units'] as Map<String, double>;

    return Scaffold(
      backgroundColor: const Color(0xFFF4F6FB),
      appBar: AppBar(
        title: const Text(
          'محول الوحدات',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.converterColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            onPressed: _copyResult,
            icon: const Icon(Icons.copy_rounded),
          ),
          IconButton(
            onPressed: _clearAll,
            icon: const Icon(Icons.refresh_rounded),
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
                  _buildCategorySelector(),
                  const SizedBox(height: 12),
                  _buildConverterCard(units),
                  const SizedBox(height: 12),
                  _buildQuickValues(),
                  if (_favorites.isNotEmpty) const SizedBox(height: 12),
                  if (_favorites.isNotEmpty) _buildFavoritesCard(),
                  if (_history.isNotEmpty) const SizedBox(height: 12),
                  if (_history.isNotEmpty) _buildHistoryCard(),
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

  Widget _buildCategorySelector() {
    final categories = _filteredCategories;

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
            'نوع التحويل',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          TextField(
            controller: _searchController,
            onChanged: (value) => setState(() => _searchQuery = value),
            decoration: InputDecoration(
              hintText: 'ابحث عن فئة',
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: _searchQuery.isEmpty
                  ? null
                  : IconButton(
                      onPressed: () {
                        _searchController.clear();
                        setState(() => _searchQuery = '');
                      },
                      icon: const Icon(Icons.close_rounded),
                    ),
              filled: true,
              fillColor: const Color(0xFFF8FAFC),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          const SizedBox(height: 10),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: categories.map((category) {
              final isSelected = selectedCategory == category;
              return FilterChip(
                selected: isSelected,
                label: Text(category),
                selectedColor: AppColors.converterColor,
                backgroundColor: const Color(0xFFE2E8F0),
                labelStyle: TextStyle(
                  color: isSelected ? Colors.white : const Color(0xFF0F172A),
                  fontWeight: FontWeight.w700,
                ),
                onSelected: (_) {
                  setState(() {
                    selectedCategory = category;
                    final units =
                        conversions[category]!['units'] as Map<String, double>;
                    fromUnit = units.keys.first;
                    toUnit = units.keys.toList()[1];
                    _convert();
                  });
                },
              );
            }).toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildConverterCard(Map<String, double> units) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF14B8A6)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        children: [
          Row(
            children: [
              const Icon(Icons.tune_rounded, color: Colors.white),
              const SizedBox(width: 8),
              Text(
                '$selectedCategory • تحويل مباشر',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.w700,
                ),
              ),
              const Spacer(),
              IconButton(
                onPressed: _toggleFavoritePair,
                icon: Icon(
                  _isFavoriteActivePair()
                      ? Icons.star_rounded
                      : Icons.star_border_rounded,
                  color: Colors.white,
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          _buildValueRow(isFrom: true, units: units),
          const SizedBox(height: 10),
          InkWell(
            onTap: _swapUnits,
            borderRadius: BorderRadius.circular(999),
            child: Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: Colors.white.withValues(alpha: 0.22),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.swap_vert_rounded, color: Colors.white),
            ),
          ),
          const SizedBox(height: 10),
          _buildValueRow(isFrom: false, units: units),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '${inputController.text.trim().isEmpty ? '0' : inputController.text.trim()} $fromUnit = $result $toUnit',
              style: const TextStyle(
                color: Colors.white,
                fontWeight: FontWeight.w700,
                fontSize: 16,
              ),
              textAlign: TextAlign.center,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildValueRow({
    required bool isFrom,
    required Map<String, double> units,
  }) {
    final value = isFrom ? fromUnit : toUnit;

    return Row(
      children: [
        Expanded(
          flex: 2,
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: isFrom
                ? TextField(
                    controller: inputController,
                    keyboardType: const TextInputType.numberWithOptions(
                      decimal: true,
                    ),
                    onChanged: (_) => _convert(),
                    decoration: const InputDecoration(
                      border: InputBorder.none,
                      hintText: 'القيمة',
                    ),
                    style: const TextStyle(
                      fontWeight: FontWeight.w700,
                      fontSize: 20,
                    ),
                  )
                : Padding(
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    child: Text(
                      result,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 20,
                        color: Color(0xFF0F172A),
                      ),
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
          ),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
            ),
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                value: value,
                isExpanded: true,
                items: units.keys
                    .map(
                      (unit) => DropdownMenuItem(
                        value: unit,
                        child: Text(unit, overflow: TextOverflow.ellipsis),
                      ),
                    )
                    .toList(),
                onChanged: (newValue) {
                  if (newValue == null) return;
                  setState(() {
                    if (isFrom) {
                      fromUnit = newValue;
                    } else {
                      toUnit = newValue;
                    }
                    _convert();
                  });
                },
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildQuickValues() {
    const quickValues = ['0.1', '1', '10', '100', '1000'];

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
            'قيم سريعة',
            style: TextStyle(fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: quickValues
                .map(
                  (value) => OutlinedButton(
                    onPressed: () {
                      inputController.text = value;
                      _convert();
                    },
                    child: Text(value),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildFavoritesCard() {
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
          const Text('المفضلة', style: TextStyle(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(
            spacing: 8,
            runSpacing: 8,
            children: _favorites
                .map(
                  (item) => ActionChip(
                    onPressed: () => _applyFavorite(item),
                    label: Text('${item.fromUnit} → ${item.toUnit}'),
                    avatar: const Icon(Icons.star_rounded, size: 16),
                  ),
                )
                .toList(),
          ),
        ],
      ),
    );
  }

  Widget _buildHistoryCard() {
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
                'آخر التحويلات',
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
              dense: true,
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(
                radius: 14,
                backgroundColor: AppColors.converterColor.withValues(
                  alpha: 0.12,
                ),
                child: const Icon(
                  Icons.history_rounded,
                  size: 15,
                  color: AppColors.converterColor,
                ),
              ),
              title: Text(
                '${_formatNumber(item.input)} ${item.fromUnit} = ${_formatNumber(item.output)} ${item.toUnit}',
              ),
              subtitle: Text(item.category),
              onTap: () {
                setState(() {
                  selectedCategory = item.category;
                  fromUnit = item.fromUnit;
                  toUnit = item.toUnit;
                  inputController.text = _formatNumber(item.input);
                  _convert();
                });
              },
            ),
          ),
        ],
      ),
    );
  }
}

class ConversionRecord {
  final String category;
  final String fromUnit;
  final String toUnit;
  final double input;
  final double output;
  final DateTime createdAt;

  const ConversionRecord({
    required this.category,
    required this.fromUnit,
    required this.toUnit,
    required this.input,
    required this.output,
    required this.createdAt,
  });
}

class FavoritePair {
  final String category;
  final String fromUnit;
  final String toUnit;

  const FavoritePair({
    required this.category,
    required this.fromUnit,
    required this.toUnit,
  });
}
