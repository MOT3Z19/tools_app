import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:sensors_plus/sensors_plus.dart';

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class LevelScreen extends StatefulWidget {
  const LevelScreen({super.key});

  @override
  State<LevelScreen> createState() => _LevelScreenState();
}

class _LevelScreenState extends State<LevelScreen> {
  double _pitch = 0.0;
  double _roll = 0.0;

  double _calibrationPitch = 0.0;
  double _calibrationRoll = 0.0;

  double _smoothedPitch = 0.0;
  double _smoothedRoll = 0.0;

  double _targetAngle = 0.0;
  bool _freezeReading = false;
  bool _orientationHorizontal = true;

  bool _isCalibrating = false;
  bool _isLevel = false;

  DateTime _lastUpdated = DateTime.now();
  DateTime? _lastFeedbackAt;

  StreamSubscription<AccelerometerEvent>? _accelerometerSubscription;
  final List<LevelMeasurement> _history = [];

  @override
  void initState() {
    super.initState();
    _startListening();
  }

  @override
  void dispose() {
    _accelerometerSubscription?.cancel();
    super.dispose();
  }

  void _startListening() {
    _accelerometerSubscription = accelerometerEventStream().listen((event) {
      if (!mounted || _freezeReading) return;

      var x = event.x;
      var y = event.y;
      var z = event.z;
      final norm = math.sqrt(x * x + y * y + z * z);
      if (norm == 0) return;

      x /= norm;
      y /= norm;
      z /= norm;

      // Stable tilt equations in range [-90, 90] for all device directions.
      final rawPitch =
          math.atan2(y, math.sqrt(x * x + z * z)) * (180 / math.pi) -
          _calibrationPitch;
      final rawRoll =
          math.atan2(-x, math.sqrt(y * y + z * z)) * (180 / math.pi) -
          _calibrationRoll;

      const alpha = 0.22;
      _smoothedPitch = _smoothedPitch * (1 - alpha) + rawPitch * alpha;
      _smoothedRoll = _smoothedRoll * (1 - alpha) + rawRoll * alpha;

      final selectedAxis = _orientationHorizontal
          ? _smoothedRoll
          : _smoothedPitch;
      final secondaryAxis = _orientationHorizontal
          ? _smoothedPitch
          : _smoothedRoll;

      setState(() {
        _pitch = _smoothedPitch;
        _roll = _smoothedRoll;
        _isLevel =
            (selectedAxis - _targetAngle).abs() < 1.2 &&
            secondaryAxis.abs() < 3;
        _lastUpdated = DateTime.now();
      });

      _maybeFeedback();
    });
  }

  void _maybeFeedback() {
    final now = DateTime.now();
    if (_lastFeedbackAt != null &&
        now.difference(_lastFeedbackAt!).inMilliseconds < 900) {
      return;
    }

    final current = _orientationHorizontal ? _roll : _pitch;
    if ((current - _targetAngle).abs() <= 1.0 || _isLevel) {
      _lastFeedbackAt = now;
      HapticFeedback.lightImpact();
    }
  }

  void _calibrate() {
    setState(() {
      _isCalibrating = true;
      _calibrationPitch += _pitch;
      _calibrationRoll += _roll;
      _pitch = 0;
      _roll = 0;
      _smoothedPitch = 0;
      _smoothedRoll = 0;
      _isLevel = true;
    });

    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Text('✅ تمت المعايرة بنجاح'),
        backgroundColor: Colors.green,
      ),
    );

    Future.delayed(const Duration(milliseconds: 450), () {
      if (!mounted) return;
      setState(() => _isCalibrating = false);
    });
  }

  void _showCalibrationWizard() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('معايرة سريعة'),
        content: const Text(
          '1) ضع الجهاز على سطح مستوٍ\n'
          '2) انتظر ثانيتين بدون حركة\n'
          '3) اضغط زر "معايرة السطح"',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('فهمت'),
          ),
        ],
      ),
    );
  }

  void _resetCalibration() {
    setState(() {
      _calibrationPitch = 0;
      _calibrationRoll = 0;
      _pitch = 0;
      _roll = 0;
      _smoothedPitch = 0;
      _smoothedRoll = 0;
      _targetAngle = 0;
    });
  }

  void _saveMeasurement() {
    final entry = LevelMeasurement(
      createdAt: DateTime.now(),
      pitch: _pitch,
      roll: _roll,
      orientation: _orientationHorizontal ? 'horizontal' : 'vertical',
    );

    setState(() {
      _history.insert(0, entry);
      if (_history.length > 12) {
        _history.removeLast();
      }
    });

    HapticFeedback.selectionClick();
    ScaffoldMessenger.of(
      context,
    ).showSnackBar(const SnackBar(content: Text('تم حفظ القياس')));
  }

  Color _stateColor() {
    if (_isLevel) return Colors.green;
    if (_pitch.abs() < 4 && _roll.abs() < 4) return Colors.orange;
    return Colors.red;
  }

  @override
  Widget build(BuildContext context) {
    final current = _orientationHorizontal ? _roll : _pitch;
    final targetDelta = (current - _targetAngle).abs();

    return Scaffold(
      backgroundColor: _isLevel ? Colors.green.shade50 : AppColors.background,
      appBar: AppBar(
        title: const Text(
          'الميزان المائي',
          style: TextStyle(color: Colors.white),
        ),
        backgroundColor: AppColors.levelColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          IconButton(
            icon: Icon(
              _orientationHorizontal ? Icons.swap_horiz : Icons.swap_vert,
            ),
            tooltip: 'تبديل الوضع',
            onPressed: () => setState(
              () => _orientationHorizontal = !_orientationHorizontal,
            ),
          ),
          IconButton(
            icon: const Icon(Icons.help_outline),
            tooltip: 'معايرة',
            onPressed: _showCalibrationWizard,
          ),
          IconButton(
            icon: const Icon(Icons.refresh),
            tooltip: 'إعادة التعيين',
            onPressed: _resetCalibration,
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
                  _buildStatusCard(targetDelta),
                  const SizedBox(height: 18),
                  _orientationHorizontal
                      ? _buildHorizontalLevel()
                      : _buildVerticalLevel(),
                  const SizedBox(height: 18),
                  _buildAngleReadings(),
                  const SizedBox(height: 12),
                  _buildTargetCard(current),
                  const SizedBox(height: 12),
                  _buildControlButtons(),
                  const SizedBox(height: 12),
                  _buildHistoryCard(),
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

  Widget _buildStatusCard(double targetDelta) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: _stateColor().withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: _stateColor(), width: 1.8),
      ),
      child: Row(
        children: [
          Icon(
            _isLevel ? Icons.check_circle : Icons.tips_and_updates,
            color: _stateColor(),
            size: 28,
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  _isCalibrating
                      ? 'جاري المعايرة...'
                      : (_isLevel ? 'متوازن' : 'غير متوازن'),
                  style: TextStyle(
                    fontWeight: FontWeight.bold,
                    color: _stateColor(),
                    fontSize: 18,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'فرق الهدف: ${targetDelta.toStringAsFixed(1)}° • آخر تحديث ${DateFormat('hh:mm:ss a').format(_lastUpdated)}',
                  style: const TextStyle(fontSize: 12),
                ),
              ],
            ),
          ),
          Switch.adaptive(
            value: _freezeReading,
            onChanged: (v) => setState(() => _freezeReading = v),
          ),
        ],
      ),
    );
  }

  Widget _buildHorizontalLevel() {
    return Container(
      height: 180,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(double.infinity, 180),
            painter: LevelGridPainter(),
          ),
          Transform.translate(
            offset: Offset((_roll - _targetAngle) * 3, 0),
            child: _bubble(),
          ),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade400, width: 2),
            ),
          ),
          Container(
            width: double.infinity,
            height: 2,
            color: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }

  Widget _buildVerticalLevel() {
    return Container(
      width: 200,
      height: 340,
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.08),
            blurRadius: 10,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          CustomPaint(
            size: const Size(200, 340),
            painter: VerticalLevelGridPainter(),
          ),
          Transform.translate(
            offset: Offset(0, (_pitch - _targetAngle) * 2.8),
            child: _bubble(),
          ),
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: Colors.grey.shade400, width: 2),
            ),
          ),
          Container(
            width: 2,
            height: double.infinity,
            color: Colors.grey.shade300,
          ),
        ],
      ),
    );
  }

  Widget _bubble() {
    return Container(
      width: 58,
      height: 58,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: _stateColor().withValues(alpha: 0.26),
        border: Border.all(color: _stateColor(), width: 3),
      ),
      child: Center(
        child: Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: _stateColor(),
          ),
        ),
      ),
    );
  }

  Widget _buildAngleReadings() {
    return Row(
      children: [
        Expanded(
          child: _angleCard('أفقي', _roll, Icons.swap_horiz, Colors.blue),
        ),
        const SizedBox(width: 10),
        Expanded(
          child: _angleCard(
            'عمودي',
            _pitch,
            Icons.swap_vert,
            Colors.deepPurple,
          ),
        ),
      ],
    );
  }

  Widget _angleCard(String title, double angle, IconData icon, Color color) {
    return Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(height: 6),
          Text(title, style: const TextStyle(fontSize: 12, color: Colors.grey)),
          const SizedBox(height: 4),
          Text(
            '${angle.toStringAsFixed(1)}°',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: color,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTargetCard(double current) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'زاوية الهدف',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Text('الهدف: ${_targetAngle.toStringAsFixed(1)}°'),
              const Spacer(),
              Text(
                'الحالي: ${current.toStringAsFixed(1)}°',
                style: const TextStyle(color: Colors.grey),
              ),
            ],
          ),
          Slider(
            value: _targetAngle,
            min: -45,
            max: 45,
            divisions: 180,
            activeColor: AppColors.levelColor,
            onChanged: (v) => setState(() => _targetAngle = v),
          ),
        ],
      ),
    );
  }

  Widget _buildControlButtons() {
    return Row(
      children: [
        Expanded(
          child: ElevatedButton.icon(
            onPressed: _calibrate,
            icon: const Icon(Icons.tune),
            label: const Text('معايرة السطح'),
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.levelColor,
              foregroundColor: Colors.white,
            ),
          ),
        ),
        const SizedBox(width: 8),
        Expanded(
          child: OutlinedButton.icon(
            onPressed: _saveMeasurement,
            icon: const Icon(Icons.save_alt),
            label: const Text('حفظ القياس'),
          ),
        ),
      ],
    );
  }

  Widget _buildHistoryCard() {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'سجل القياسات',
            style: TextStyle(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          if (_history.isEmpty)
            const Text(
              'لا يوجد قياسات محفوظة بعد.',
              style: TextStyle(color: Colors.grey),
            )
          else
            ..._history
                .take(5)
                .map(
                  (e) => ListTile(
                    dense: true,
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.history, size: 18),
                    title: Text(
                      'P: ${e.pitch.toStringAsFixed(1)}°  •  R: ${e.roll.toStringAsFixed(1)}°',
                    ),
                    subtitle: Text(
                      '${DateFormat('hh:mm:ss a').format(e.createdAt)} • ${e.orientation}',
                    ),
                  ),
                ),
        ],
      ),
    );
  }
}

class LevelMeasurement {
  final DateTime createdAt;
  final double pitch;
  final double roll;
  final String orientation;

  LevelMeasurement({
    required this.createdAt,
    required this.pitch,
    required this.roll,
    required this.orientation,
  });
}

class LevelGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1;

    for (int i = 0; i <= 10; i++) {
      final x = (size.width / 10) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (int i = 0; i <= 5; i++) {
      final y = (size.height / 5) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

class VerticalLevelGridPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.grey.shade300
      ..strokeWidth = 1;

    for (int i = 0; i <= 5; i++) {
      final x = (size.width / 5) * i;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), paint);
    }
    for (int i = 0; i <= 10; i++) {
      final y = (size.height / 10) * i;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), paint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
