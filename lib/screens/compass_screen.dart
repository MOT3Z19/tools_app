import 'dart:math' as math;
import 'package:flutter/material.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:geolocator/geolocator.dart';
import 'package:permission_handler/permission_handler.dart';
import '../../utils/colors.dart';
import '../../widgets/ad_banner_widget.dart';

class CompassScreen extends StatefulWidget {
  const CompassScreen({super.key});

  @override
  State<CompassScreen> createState() => _CompassScreenState();
}

class _CompassScreenState extends State<CompassScreen> {
  double? _heading = 0;
  bool _hasPermissions = false;
  bool _isLoading = true;
  Position? _currentPosition;
  double? _qiblaDirection;
  bool _showQibla = false;

  // إحداثيات الكعبة المشرفة
  static const double kaabaLat = 21.4225;
  static const double kaabaLng = 39.8262;

  @override
  void initState() {
    super.initState();
    _initCompass();
  }

  Future<void> _initCompass() async {
    setState(() => _isLoading = true);

    // طلب الأذونات
    await _requestPermissions();

    if (_hasPermissions) {
      // الحصول على الموقع
      await _getCurrentLocation();

      // الاستماع لتغييرات البوصلة
      FlutterCompass.events?.listen((event) {
        if (mounted) {
          setState(() {
            _heading = event.heading;
          });
        }
      });
    }

    setState(() => _isLoading = false);
  }

  Future<void> _requestPermissions() async {
    // طلب إذن الموقع
    final locationStatus = await Permission.location.request();

    setState(() {
      _hasPermissions = locationStatus.isGranted;
    });

    if (!_hasPermissions) {
      _showPermissionDialog();
    }
  }

  Future<void> _getCurrentLocation() async {
    try {
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      );

      setState(() {
        _currentPosition = position;
        _qiblaDirection = _calculateQiblaDirection(position);
      });
    } catch (e) {
      print('Error getting location: $e');
    }
  }

  double _calculateQiblaDirection(Position position) {
    // حساب اتجاه القبلة باستخدام الصيغة الجغرافية
    double lat1 = _degreesToRadians(position.latitude);
    double lng1 = _degreesToRadians(position.longitude);
    double lat2 = _degreesToRadians(kaabaLat);
    double lng2 = _degreesToRadians(kaabaLng);

    double dLng = lng2 - lng1;

    double y = math.sin(dLng) * math.cos(lat2);
    double x = math.cos(lat1) * math.sin(lat2) -
        math.sin(lat1) * math.cos(lat2) * math.cos(dLng);

    double bearing = math.atan2(y, x);
    bearing = _radiansToDegrees(bearing);
    bearing = (bearing + 360) % 360;

    return bearing;
  }

  double _degreesToRadians(double degrees) {
    return degrees * math.pi / 180;
  }

  double _radiansToDegrees(double radians) {
    return radians * 180 / math.pi;
  }

  String _getDirection(double heading) {
    if (heading >= 337.5 || heading < 22.5) return 'شمال';
    if (heading >= 22.5 && heading < 67.5) return 'شمال شرق';
    if (heading >= 67.5 && heading < 112.5) return 'شرق';
    if (heading >= 112.5 && heading < 157.5) return 'جنوب شرق';
    if (heading >= 157.5 && heading < 202.5) return 'جنوب';
    if (heading >= 202.5 && heading < 247.5) return 'جنوب غرب';
    if (heading >= 247.5 && heading < 292.5) return 'غرب';
    if (heading >= 292.5 && heading < 337.5) return 'شمال غرب';
    return 'غير معروف';
  }

  void _showPermissionDialog() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إذن الموقع مطلوب'),
        content: const Text(
          'لاستخدام البوصلة واتجاه القبلة، يجب السماح بالوصول للموقع.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              openAppSettings();
            },
            child: const Text('فتح الإعدادات'),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('البوصلة', style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.compassColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (_qiblaDirection != null)
            IconButton(
              icon: Icon(_showQibla ? Icons.explore : Icons.mosque),
              tooltip: _showQibla ? 'البوصلة' : 'اتجاه القبلة',
              onPressed: () {
                setState(() {
                  _showQibla = !_showQibla;
                });
              },
            ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator())
          : !_hasPermissions
          ? _buildPermissionRequired()
          : Column(
        children: [
          Expanded(
            child: _buildCompassBody(),
          ),
        ],
      ),
    );
  }

  Widget _buildPermissionRequired() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.location_off,
              size: 80,
              color: AppColors.compassColor.withOpacity(0.5),
            ),
            const SizedBox(height: 24),
            Text(
              'إذن الموقع مطلوب',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.bold,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              'لاستخدام البوصلة واتجاه القبلة، يرجى السماح بالوصول للموقع',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 16,
                color: AppColors.textSecondary,
              ),
            ),
            const SizedBox(height: 32),
            ElevatedButton.icon(
              onPressed: () async {
                await _requestPermissions();
                if (_hasPermissions) {
                  _initCompass();
                }
              },
              icon: const Icon(Icons.settings),
              label: const Text('طلب الإذن'),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.compassColor,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(
                  horizontal: 32,
                  vertical: 16,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildCompassBody() {
    return SingleChildScrollView(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            // معلومات الموقع
            if (_currentPosition != null)
              _buildLocationInfo(),

            const SizedBox(height: 24),

            // البوصلة أو اتجاه القبلة
            _showQibla ? _buildQiblaCompass() : _buildMainCompass(),

            const SizedBox(height: 24),

            // معلومات الاتجاه
            _buildDirectionInfo(),
          ],
        ),
      ),
    );
  }

  Widget _buildLocationInfo() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(Icons.location_on, color: AppColors.compassColor),
              const SizedBox(width: 8),
              Text(
                'موقعك الحالي',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text(
                    'خط العرض',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _currentPosition!.latitude.toStringAsFixed(4),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              Container(
                width: 1,
                height: 40,
                color: Colors.grey.shade300,
              ),
              Column(
                children: [
                  Text(
                    'خط الطول',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.textSecondary,
                    ),
                  ),
                  Text(
                    _currentPosition!.longitude.toStringAsFixed(4),
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMainCompass() {
    return Container(
      width: 300,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // دائرة الخلفية
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.grey.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
          ),

          // البوصلة الدوارة
          Transform.rotate(
            angle: ((_heading ?? 0) * (math.pi / 180) * -1),
            child: Container(
              width: 260,
              height: 260,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                gradient: RadialGradient(
                  colors: [
                    AppColors.compassColor.withOpacity(0.1),
                    Colors.white,
                  ],
                ),
              ),
              child: Stack(
                children: [
                  // الاتجاهات الرئيسية
                  _buildDirectionMarker('N', 0, Colors.red),
                  _buildDirectionMarker('E', 90, Colors.black),
                  _buildDirectionMarker('S', 180, Colors.black),
                  _buildDirectionMarker('W', 270, Colors.black),

                  // العلامات الفرعية
                  for (int i = 0; i < 360; i += 30)
                    if (i % 90 != 0) _buildSmallMarker(i),

                  // إبرة البوصلة
                  Center(
                    child: Container(
                      width: 6,
                      height: 120,
                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(3),
                        gradient: const LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [Colors.red, Colors.white],
                          stops: [0.0, 0.5],
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // نقطة المركز
          Container(
            width: 20,
            height: 20,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: AppColors.compassColor,
              border: Border.all(color: Colors.white, width: 3),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildQiblaCompass() {
    double qiblaAngle = (_qiblaDirection ?? 0) - (_heading ?? 0);

    return Container(
      width: 300,
      height: 300,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // دائرة الخلفية
          Container(
            width: 280,
            height: 280,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: Colors.white,
              boxShadow: [
                BoxShadow(
                  color: Colors.green.withOpacity(0.3),
                  blurRadius: 20,
                  spreadRadius: 5,
                ),
              ],
            ),
          ),

          // اتجاه القبلة
          Transform.rotate(
            angle: qiblaAngle * (math.pi / 180),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.mosque,
                  size: 60,
                  color: Colors.green.shade700,
                ),
                const SizedBox(height: 8),
                Container(
                  width: 4,
                  height: 80,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(2),
                    color: Colors.green.shade700,
                  ),
                ),
              ],
            ),
          ),

          // النص المركزي
          Positioned(
            bottom: 80,
            child: Container(
              padding: const EdgeInsets.symmetric(
                horizontal: 16,
                vertical: 8,
              ),
              decoration: BoxDecoration(
                color: Colors.green.shade700,
                borderRadius: BorderRadius.circular(20),
              ),
              child: const Text(
                '🕋 الكعبة',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDirectionMarker(String label, double angle, Color color) {
    return Transform.rotate(
      angle: angle * (math.pi / 180),
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.only(top: 10),
          child: Transform.rotate(
            angle: -angle * (math.pi / 180),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildSmallMarker(int angle) {
    return Transform.rotate(
      angle: angle * (math.pi / 180),
      child: Align(
        alignment: Alignment.topCenter,
        child: Container(
          margin: const EdgeInsets.only(top: 8),
          width: 2,
          height: 10,
          color: Colors.grey,
        ),
      ),
    );
  }

  Widget _buildDirectionInfo() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.grey.withOpacity(0.1),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                _showQibla ? Icons.mosque : Icons.explore,
                color: _showQibla ? Colors.green : AppColors.compassColor,
                size: 28,
              ),
              const SizedBox(width: 12),
              Text(
                _showQibla ? 'اتجاه القبلة' : 'الاتجاه',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(
            _showQibla
                ? '${(_qiblaDirection ?? 0).toStringAsFixed(1)}°'
                : '${(_heading ?? 0).toStringAsFixed(1)}°',
            style: TextStyle(
              fontSize: 48,
              fontWeight: FontWeight.bold,
              color: _showQibla ? Colors.green.shade700 : AppColors.primary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            _showQibla ? 'باتجاه الكعبة المشرفة' : _getDirection(_heading ?? 0),
            style: TextStyle(
              fontSize: 20,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }
}