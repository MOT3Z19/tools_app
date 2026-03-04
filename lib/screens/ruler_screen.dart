import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class RulerScreen extends StatefulWidget {
  const RulerScreen({super.key});

  @override
  State<RulerScreen> createState() => _RulerScreenState();
}

class _RulerScreenState extends State<RulerScreen> {
  String _selectedUnit = 'سم';
  bool _isVertical = false;
  bool _darkMode = false;
  bool _fullScreen = false;

  double _pixelsPerCm = 38.0;
  bool _isCalibrated = false;
  double _zoom = 1.0;

  double _measurementStart = 0;
  double _measurementEnd = 0;
  bool _isMeasuring = false;

  int _lastHapticStep = -1;

  final List<MeasurementHistoryItem> _history = [];

  final Map<String, double> _unitFactors = {
    'سم': 1.0,
    'مم': 10.0,
    'بوصة': 0.3937008,
  };

  @override
  void initState() {
    super.initState();
    _estimatePixelsPerCm();
  }

  void _estimatePixelsPerCm() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final mediaQuery = MediaQuery.of(context);
      final screenWidth = mediaQuery.size.width;
      final devicePixelRatio = mediaQuery.devicePixelRatio;
      setState(() {
        _pixelsPerCm = (screenWidth * devicePixelRatio) / 15.0;
      });
    });
  }

  double get _effectivePixelsPerCm => _pixelsPerCm * _zoom;

  double _pixelsToSelectedUnit(double pixels) {
    final inCm = pixels / _effectivePixelsPerCm;
    return inCm * _unitFactors[_selectedUnit]!;
  }

  double _pixelsToCm(double pixels) {
    return pixels / _effectivePixelsPerCm;
  }

  double _pixelsToInch(double pixels) {
    return _pixelsToCm(pixels) * _unitFactors['بوصة']!;
  }

  String get _mainDistance {
    if (!_isMeasuring) return '0.00 $_selectedUnit';
    final distance = (_measurementEnd - _measurementStart).abs();
    return '${_pixelsToSelectedUnit(distance).toStringAsFixed(2)} $_selectedUnit';
  }

  String get _secondaryDistance {
    if (!_isMeasuring) return '0.00 سم • 0.00 بوصة';
    final distance = (_measurementEnd - _measurementStart).abs();
    return '${_pixelsToCm(distance).toStringAsFixed(2)} سم • ${_pixelsToInch(distance).toStringAsFixed(2)} بوصة';
  }

  void _addHistory() {
    if (!_isMeasuring) return;
    final pixels = (_measurementEnd - _measurementStart).abs();
    final value = _pixelsToSelectedUnit(pixels);
    if (value <= 0) return;

    _history.insert(
      0,
      MeasurementHistoryItem(
        value: value,
        unit: _selectedUnit,
        cm: _pixelsToCm(pixels),
        inch: _pixelsToInch(pixels),
        date: DateTime.now(),
      ),
    );

    if (_history.length > 8) {
      _history.removeLast();
    }
  }

  void _resetMeasurement() {
    setState(() {
      _isMeasuring = false;
      _measurementStart = 0;
      _measurementEnd = 0;
      _lastHapticStep = -1;
    });
  }

  void _checkHaptic() {
    if (!_isMeasuring) return;
    final pixels = (_measurementEnd - _measurementStart).abs();
    final value = _pixelsToSelectedUnit(pixels);
    final currentStep = value.floor();
    if (currentStep != _lastHapticStep && currentStep > 0) {
      _lastHapticStep = currentStep;
      HapticFeedback.selectionClick();
    }
  }

  void _showCalibrationDialog() {
    final pxController = TextEditingController(
      text: _pixelsPerCm.toStringAsFixed(2),
    );
    final realController = TextEditingController(text: '8.56');
    final measuredController = TextEditingController(text: '8.56');

    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('معايرة المسطرة'),
        content: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'يمكنك الضبط يدويًا أو معايرة سريعة باستخدام طول معروف مثل بطاقة بنكية (8.56 سم).',
                style: TextStyle(fontSize: 13),
              ),
              const SizedBox(height: 12),
              TextField(
                controller: pxController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Pixels per cm',
                  suffixText: 'px/cm',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: realController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'الطول الحقيقي',
                  suffixText: 'سم',
                ),
              ),
              const SizedBox(height: 10),
              TextField(
                controller: measuredController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'الطول الظاهر الآن على الشاشة',
                  suffixText: 'سم',
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              final real = double.tryParse(realController.text.trim());
              final measured = double.tryParse(measuredController.text.trim());
              if (real == null ||
                  measured == null ||
                  real <= 0 ||
                  measured <= 0) {
                return;
              }
              final corrected = _pixelsPerCm * (measured / real);
              pxController.text = corrected.toStringAsFixed(2);
            },
            child: const Text('معايرة تلقائية'),
          ),
          ElevatedButton(
            onPressed: () {
              final value = double.tryParse(pxController.text.trim());
              if (value == null || value <= 0) {
                return;
              }
              setState(() {
                _pixelsPerCm = value;
                _isCalibrated = true;
              });
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(
                  content: Text('تم حفظ المعايرة بنجاح'),
                  behavior: SnackBarBehavior.floating,
                ),
              );
            },
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.rulerColor,
            ),
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }

  void _copyCurrentMeasurement() {
    if (!_isMeasuring) return;
    final text = 'القياس: $_mainDistance\n$_secondaryDistance';
    Clipboard.setData(ClipboardData(text: text));
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('تم نسخ القياس'),
        behavior: SnackBarBehavior.floating,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final bg = _darkMode ? const Color(0xFF0F172A) : const Color(0xFFF4F6FB);
    final textColor = _darkMode ? Colors.white : const Color(0xFF0F172A);

    return Scaffold(
      backgroundColor: bg,
      appBar: _fullScreen
          ? null
          : AppBar(
              title: const Text(
                'Ruler Pro',
                style: TextStyle(color: Colors.white),
              ),
              backgroundColor: AppColors.rulerColor,
              iconTheme: const IconThemeData(color: Colors.white),
              actions: [
                IconButton(
                  onPressed: () => setState(() => _isVertical = !_isVertical),
                  icon: Icon(
                    _isVertical
                        ? Icons.stay_current_landscape_rounded
                        : Icons.stay_current_portrait_rounded,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _darkMode = !_darkMode),
                  icon: Icon(
                    _darkMode
                        ? Icons.light_mode_rounded
                        : Icons.dark_mode_rounded,
                  ),
                ),
                IconButton(
                  onPressed: () => setState(() => _fullScreen = true),
                  icon: const Icon(Icons.fullscreen_rounded),
                ),
                IconButton(
                  onPressed: _showCalibrationDialog,
                  icon: const Icon(Icons.tune_rounded),
                ),
              ],
            ),
      body: Column(
        children: [
          if (!_fullScreen) _buildControlPanel(textColor),
          Expanded(child: _buildRulerCanvas()),
          if (!_fullScreen)
            const AdBannerWidget(
              margin: EdgeInsets.symmetric(vertical: 4),
              showCloseButton: true,
            ),
          if (_fullScreen)
            SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildMiniAction(
                        'خروج',
                        Icons.fullscreen_exit_rounded,
                        () => setState(() => _fullScreen = false),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMiniAction(
                        'تبديل',
                        Icons.screen_rotation_rounded,
                        () => setState(() => _isVertical = !_isVertical),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: _buildMiniAction(
                        'تصفير',
                        Icons.refresh_rounded,
                        _resetMeasurement,
                      ),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildMiniAction(String label, IconData icon, VoidCallback onTap) {
    return ElevatedButton.icon(
      onPressed: onTap,
      icon: Icon(icon, size: 16),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: const Color(0xFF1E293B),
        foregroundColor: Colors.white,
      ),
    );
  }

  Widget _buildControlPanel(Color textColor) {
    return Container(
      padding: const EdgeInsets.all(14),
      child: Column(
        children: [
          Row(
            children: [
              Expanded(child: _buildUnitSelector()),
              const SizedBox(width: 10),
              Expanded(child: _buildMeasurementDisplay()),
            ],
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: Slider(
                  value: _zoom,
                  min: 0.8,
                  max: 1.8,
                  divisions: 10,
                  label: 'x${_zoom.toStringAsFixed(1)}',
                  onChanged: (v) => setState(() => _zoom = v),
                ),
              ),
              Text(
                'Zoom x${_zoom.toStringAsFixed(1)}',
                style: TextStyle(color: textColor),
              ),
            ],
          ),
          Row(
            children: [
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _copyCurrentMeasurement,
                  icon: const Icon(Icons.copy_rounded),
                  label: const Text('نسخ'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _resetMeasurement,
                  icon: const Icon(Icons.refresh_rounded),
                  label: const Text('تصفير'),
                ),
              ),
              const SizedBox(width: 8),
              Expanded(
                child: OutlinedButton.icon(
                  onPressed: _showCalibrationDialog,
                  icon: const Icon(Icons.tune_rounded),
                  label: const Text('معايرة'),
                ),
              ),
            ],
          ),
          if (!_isCalibrated)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: const Color(0xFFFFFBEB),
                borderRadius: BorderRadius.circular(10),
                border: Border.all(color: const Color(0xFFF59E0B)),
              ),
              child: const Row(
                children: [
                  Icon(
                    Icons.info_outline_rounded,
                    color: Color(0xFFD97706),
                    size: 18,
                  ),
                  SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      'لأفضل دقة: قم بالمعايرة مرة واحدة.',
                      style: TextStyle(fontSize: 12, color: Color(0xFF92400E)),
                    ),
                  ),
                ],
              ),
            ),
          if (_history.isNotEmpty)
            Container(
              margin: const EdgeInsets.only(top: 10),
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: _darkMode ? const Color(0xFF111827) : Colors.white,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'آخر القياسات',
                    style: TextStyle(
                      fontWeight: FontWeight.bold,
                      color: textColor,
                    ),
                  ),
                  const SizedBox(height: 6),
                  ..._history.map(
                    (item) => Padding(
                      padding: const EdgeInsets.only(bottom: 4),
                      child: Text(
                        '${item.value.toStringAsFixed(2)} ${item.unit} • ${item.cm.toStringAsFixed(2)} سم • ${item.inch.toStringAsFixed(2)} بوصة',
                        style: TextStyle(
                          fontSize: 12,
                          color: textColor.withValues(alpha: 0.75),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildUnitSelector() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      decoration: BoxDecoration(
        color: AppColors.rulerColor.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: AppColors.rulerColor.withValues(alpha: 0.5)),
      ),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<String>(
          value: _selectedUnit,
          isExpanded: true,
          items: _unitFactors.keys
              .map((unit) => DropdownMenuItem(value: unit, child: Text(unit)))
              .toList(),
          onChanged: (value) {
            if (value == null) return;
            setState(() => _selectedUnit = value);
          },
        ),
      ),
    );
  }

  Widget _buildMeasurementDisplay() {
    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: AppColors.rulerColor,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'المسافة',
            style: TextStyle(color: Colors.white70, fontSize: 11),
          ),
          Text(
            _mainDistance,
            style: const TextStyle(
              color: Colors.white,
              fontWeight: FontWeight.bold,
              fontSize: 17,
            ),
          ),
          Text(
            _secondaryDistance,
            style: const TextStyle(color: Colors.white70, fontSize: 11),
          ),
        ],
      ),
    );
  }

  Widget _buildRulerCanvas() {
    final rulerBg = _darkMode ? const Color(0xFF0B1220) : Colors.white;

    return GestureDetector(
      onPanStart: (details) {
        setState(() {
          _isMeasuring = true;
          _lastHapticStep = -1;
          final p = _isVertical
              ? details.localPosition.dy
              : details.localPosition.dx;
          _measurementStart = p;
          _measurementEnd = p;
        });
      },
      onPanUpdate: (details) {
        setState(() {
          _measurementEnd = _isVertical
              ? details.localPosition.dy
              : details.localPosition.dx;
          _checkHaptic();
        });
      },
      onPanEnd: (_) {
        setState(() {
          _addHistory();
        });
      },
      child: Container(
        color: rulerBg,
        child: Stack(
          children: [
            CustomPaint(
              size: Size.infinite,
              painter: RulerPainter(
                pixelsPerCm: _effectivePixelsPerCm,
                isVertical: _isVertical,
                selectedUnit: _selectedUnit,
                unitFactor: _unitFactors[_selectedUnit]!,
                rulerColor: AppColors.rulerColor,
                darkMode: _darkMode,
              ),
            ),
            if (_isMeasuring)
              CustomPaint(
                size: Size.infinite,
                painter: MeasurementPainter(
                  start: _measurementStart,
                  end: _measurementEnd,
                  isVertical: _isVertical,
                  color: AppColors.rulerColor,
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class RulerPainter extends CustomPainter {
  final double pixelsPerCm;
  final bool isVertical;
  final String selectedUnit;
  final double unitFactor;
  final Color rulerColor;
  final bool darkMode;

  const RulerPainter({
    required this.pixelsPerCm,
    required this.isVertical,
    required this.selectedUnit,
    required this.unitFactor,
    required this.rulerColor,
    required this.darkMode,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = darkMode ? const Color(0xFF93C5FD) : rulerColor
      ..strokeWidth = 1.2;

    final textColor = darkMode ? const Color(0xFFDBEAFE) : rulerColor;

    final textPainter = TextPainter(
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    );

    final dimension = isVertical ? size.height : size.width;
    final pixelsPerUnit = pixelsPerCm / unitFactor;

    final subdivisions = selectedUnit == 'مم' ? 2 : 10;
    final minorStep = pixelsPerUnit / subdivisions;

    for (double i = 0; i <= dimension; i += minorStep) {
      final isMainLine =
          (i / pixelsPerUnit - (i / pixelsPerUnit).round()).abs() < 0.001;
      final isMidLine =
          !isMainLine &&
          (i / (pixelsPerUnit / 2) - (i / (pixelsPerUnit / 2)).round()).abs() <
              0.001;

      final lineLength = isMainLine
          ? 42.0
          : isMidLine
          ? 26.0
          : 15.0;

      if (isVertical) {
        canvas.drawLine(Offset(0, i), Offset(lineLength, i), linePaint);
      } else {
        canvas.drawLine(Offset(i, 0), Offset(i, lineLength), linePaint);
      }

      if (isMainLine && i > 0) {
        final number = (i / pixelsPerUnit).round();
        textPainter.text = TextSpan(
          text: number.toString(),
          style: TextStyle(
            color: textColor,
            fontSize: 12,
            fontWeight: FontWeight.w700,
          ),
        );
        textPainter.layout();

        if (isVertical) {
          textPainter.paint(
            canvas,
            Offset(lineLength + 5, i - textPainter.height / 2),
          );
        } else {
          textPainter.paint(
            canvas,
            Offset(i - textPainter.width / 2, lineLength + 5),
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(covariant RulerPainter oldDelegate) {
    return oldDelegate.pixelsPerCm != pixelsPerCm ||
        oldDelegate.isVertical != isVertical ||
        oldDelegate.selectedUnit != selectedUnit ||
        oldDelegate.darkMode != darkMode;
  }
}

class MeasurementPainter extends CustomPainter {
  final double start;
  final double end;
  final bool isVertical;
  final Color color;

  const MeasurementPainter({
    required this.start,
    required this.end,
    required this.isVertical,
    required this.color,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final linePaint = Paint()
      ..color = color
      ..strokeWidth = 2.5;

    final pointPaint = Paint()
      ..color = color.withValues(alpha: 0.32)
      ..style = PaintingStyle.fill;

    if (isVertical) {
      final x = size.width / 2;
      canvas.drawLine(Offset(x, start), Offset(x, end), linePaint);
      canvas.drawCircle(Offset(x, start), 8, pointPaint);
      canvas.drawCircle(Offset(x, end), 8, pointPaint);
    } else {
      final y = size.height / 2;
      canvas.drawLine(Offset(start, y), Offset(end, y), linePaint);
      canvas.drawCircle(Offset(start, y), 8, pointPaint);
      canvas.drawCircle(Offset(end, y), 8, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant MeasurementPainter oldDelegate) {
    return oldDelegate.start != start ||
        oldDelegate.end != end ||
        oldDelegate.isVertical != isVertical ||
        oldDelegate.color != color;
  }
}

class MeasurementHistoryItem {
  final double value;
  final String unit;
  final double cm;
  final double inch;
  final DateTime date;

  const MeasurementHistoryItem({
    required this.value,
    required this.unit,
    required this.cm,
    required this.inch,
    required this.date,
  });
}
