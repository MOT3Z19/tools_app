import 'package:flutter/material.dart';
import 'package:hijri/hijri_calendar.dart';
import '../../utils/colors.dart';

class DateConverterScreen extends StatefulWidget {
  const DateConverterScreen({super.key});

  @override
  State<DateConverterScreen> createState() => _DateConverterScreenState();
}

class _DateConverterScreenState extends State<DateConverterScreen> {
  DateTime _selectedDate = DateTime.now();
  String _convertedHijri = '';
  String _convertedGregorian = '';
  bool _isConvertingToHijri = true;
  String _hijriMonthName = '';
  String _gregorianMonthName = '';

  // أشهر السنة الهجرية
  final List<String> _hijriMonths = [
    'محرم', 'صفر', 'ربيع الأول', 'ربيع الثاني',
    'جمادى الأولى', 'جمادى الآخرة', 'رجب', 'شعبان',
    'رمضان', 'شوال', 'ذو القعدة', 'ذو الحجة'
  ];

  // أشهر السنة الميلادية
  final List<String> _gregorianMonths = [
    'يناير', 'فبراير', 'مارس', 'أبريل', 'مايو', 'يونيو',
    'يوليو', 'أغسطس', 'سبتمبر', 'أكتوبر', 'نوفمبر', 'ديسمبر'
  ];

  @override
  void initState() {
    super.initState();
    _convertDate();
  }

  void _convertDate() {
    if (_isConvertingToHijri) {
      // تحويل من ميلادي إلى هجري
      HijriCalendar hijri = HijriCalendar.fromDate(_selectedDate);
      _convertedHijri = '${hijri.hDay} ${_hijriMonths[hijri.hMonth - 1]} ${hijri.hYear} هـ';
      _hijriMonthName = _hijriMonths[hijri.hMonth - 1];

      // اسم اليوم بالعربية
      String dayName = _getArabicDayName(_selectedDate.weekday);

      setState(() {
        _convertedHijri = '$dayName، $_convertedHijri';
      });
    } else {
      // تحويل من هجري إلى ميلادي (مثال بسيط - في التطبيق الحقيقي استخدم مكتبة متقدمة)
      _convertedGregorian = _selectedDate.toString().split(' ')[0];
      _gregorianMonthName = _gregorianMonths[_selectedDate.month - 1];

      // اسم اليوم بالعربية
      String dayName = _getArabicDayName(_selectedDate.weekday);

      setState(() {
        _convertedGregorian = '$dayName، ${_selectedDate.day} $_gregorianMonthName ${_selectedDate.year}';
      });
    }
  }

  String _getArabicDayName(int weekday) {
    switch (weekday) {
      case 1: return 'الاثنين';
      case 2: return 'الثلاثاء';
      case 3: return 'الأربعاء';
      case 4: return 'الخميس';
      case 5: return 'الجمعة';
      case 6: return 'السبت';
      case 7: return 'الأحد';
      default: return '';
    }
  }

  Future<void> _selectDate(BuildContext context) async {
    final DateTime? picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(1900),
      lastDate: DateTime(2100),
      locale: const Locale('ar', 'SA'),
      builder: (BuildContext context, Widget? child) {
        return Theme(
          data: ThemeData.light().copyWith(
            colorScheme: ColorScheme.light(
              primary: AppColors.primary,
              onPrimary: Colors.white,
            ),
            dialogBackgroundColor: Colors.white,
          ),
          child: child!,
        );
      },
    );

    if (picked != null && picked != _selectedDate) {
      setState(() {
        _selectedDate = picked;
        _convertDate();
      });
    }
  }

  void _toggleConversionDirection() {
    setState(() {
      _isConvertingToHijri = !_isConvertingToHijri;
      _convertDate();
    });
  }

  Widget _buildDateCard({
    required String title,
    required String date,
    required String monthName,
    required Color color,
    required IconData icon,
  }) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [
            color.withOpacity(0.1),
            color.withOpacity(0.05),
          ],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.2)),
      ),
      child: Column(
        children: [
          Row(
            children: [
              Icon(icon, color: color, size: 28),
              const SizedBox(width: 12),
              Text(
                title,
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: color,
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),
          Text(
            monthName,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: color.withOpacity(0.8),
            ),
          ),
          const SizedBox(height: 8),
          Text(
            date,
            style: const TextStyle(
              fontSize: 32,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
            textAlign: TextAlign.center,
          ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({
    required String title,
    required String description,
    required IconData icon,
    required Color color,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: color.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: color.withOpacity(0.1)),
      ),
      child: Row(
        children: [
          Icon(icon, color: color, size: 24),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  title,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: color,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  description,
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // العنوان
              Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back),
                    onPressed: () => Navigator.pop(context),
                    color: AppColors.textPrimary,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'محول التاريخ',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Text(
                'تحويل بين التقويم الهجري والميلادي',
                style: TextStyle(
                  fontSize: 16,
                  color: AppColors.textSecondary,
                ),
              ),

              const SizedBox(height: 24),

              // بطاقة التاريخ الحالي
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 20,
                      offset: const Offset(0, 10),
                    ),
                  ],
                ),
                child: Column(
                  children: [
                    // عنوان البطاقة
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'التاريخ المحدد',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: AppColors.textPrimary,
                          ),
                        ),
                        Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(20),
                          ),
                          child: Text(
                            _isConvertingToHijri ? 'ميلادي → هجري' : 'هجري → ميلادي',
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w600,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ],
                    ),

                    const SizedBox(height: 20),

                    // عرض التاريخ
                    GestureDetector(
                      onTap: () => _selectDate(context),
                      child: Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: AppColors.background,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(
                            color: AppColors.primary.withOpacity(0.2),
                            width: 2,
                          ),
                        ),
                        child: Column(
                          children: [
                            Text(
                              _isConvertingToHijri
                                  ? '${_selectedDate.day} ${_gregorianMonths[_selectedDate.month - 1]} ${_selectedDate.year}'
                                  : '${_hijriMonthName.isNotEmpty ? _hijriMonthName : ''}',
                              style: TextStyle(
                                fontSize: 32,
                                fontWeight: FontWeight.bold,
                                color: AppColors.primary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              _getArabicDayName(_selectedDate.weekday),
                              style: TextStyle(
                                fontSize: 20,
                                color: AppColors.textSecondary,
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(
                              'اضغط لتغيير التاريخ',
                              style: TextStyle(
                                fontSize: 14,
                                color: AppColors.textSecondary.withOpacity(0.7),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),

                    const SizedBox(height: 20),

                    // زر تبديل الاتجاه
                    ElevatedButton.icon(
                      onPressed: _toggleConversionDirection,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        padding: const EdgeInsets.symmetric(
                          horizontal: 24,
                          vertical: 16,
                        ),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                        elevation: 0,
                      ),
                      icon: const Icon(
                        Icons.swap_horiz,
                        color: Colors.white,
                      ),
                      label: const Text(
                        'تبديل اتجاه التحويل',
                        style: TextStyle(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // نتيجة التحويل
              _buildDateCard(
                title: _isConvertingToHijri ? 'التاريخ الهجري' : 'التاريخ الميلادي',
                date: _isConvertingToHijri ? _convertedHijri : _convertedGregorian,
                monthName: _isConvertingToHijri ? _hijriMonthName : _gregorianMonthName,
                color: _isConvertingToHijri
                    ? const Color(0xFF673AB7)
                    : const Color(0xFF2196F3),
                icon: _isConvertingToHijri
                    ? Icons.mosque_outlined
                    : Icons.public,
              ),

              const SizedBox(height: 24),

              // معلومات عن التقويمين
              Text(
                'معلومات عن التقويمات',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: AppColors.textPrimary,
                ),
              ),
              const SizedBox(height: 16),

              _buildInfoCard(
                title: 'التقويم الهجري',
                description: 'يعتمد على دورة القمر، يتكون من 12 شهراً قمرياً (354 يوماً تقريباً)',
                icon: Icons.nightlight_round,
                color: const Color(0xFF673AB7),
              ),

              const SizedBox(height: 12),

              _buildInfoCard(
                title: 'التقويم الميلادي',
                description: 'يعتمد على دورة الشمس، يتكون من 12 شهراً (365 يوماً)',
                icon: Icons.wb_sunny_outlined,
                color: const Color(0xFF2196F3),
              ),

              const SizedBox(height: 12),

              _buildInfoCard(
                title: 'فارق السنوات',
                description: 'هناك فرق 11 يوماً بين السنة الهجرية والميلادية',
                icon: Icons.timeline,
                color: const Color(0xFF4CAF50),
              ),

              const SizedBox(height: 24),

              // أشهر السنة
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.withOpacity(0.1),
                      blurRadius: 10,
                      offset: const Offset(0, 5),
                    ),
                  ],
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'أشهر السنة ${_isConvertingToHijri ? 'الهجرية' : 'الميلادية'}',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: AppColors.textPrimary,
                      ),
                    ),
                    const SizedBox(height: 16),
                    GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3,
                        crossAxisSpacing: 10,
                        mainAxisSpacing: 10,
                        childAspectRatio: 1.5,
                      ),
                      itemCount: _isConvertingToHijri
                          ? _hijriMonths.length
                          : _gregorianMonths.length,
                      itemBuilder: (context, index) {
                        final monthName = _isConvertingToHijri
                            ? _hijriMonths[index]
                            : _gregorianMonths[index];
                        final isCurrentMonth = _isConvertingToHijri
                            ? monthName == _hijriMonthName
                            : monthName == _gregorianMonthName;

                        return Container(
                          decoration: BoxDecoration(
                            color: isCurrentMonth
                                ? AppColors.primary.withOpacity(0.1)
                                : Colors.grey.shade100,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(
                              color: isCurrentMonth
                                  ? AppColors.primary
                                  : Colors.grey.shade300,
                              width: isCurrentMonth ? 2 : 1,
                            ),
                          ),
                          child: Center(
                            child: Text(
                              monthName,
                              style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w600,
                                color: isCurrentMonth
                                    ? AppColors.primary
                                    : AppColors.textPrimary,
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 24),

              // ملاحظات مهمة
              Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.amber.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(20),
                  border: Border.all(color: Colors.amber.withOpacity(0.2)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(
                          Icons.info_outline,
                          color: Colors.amber.shade700,
                        ),
                        const SizedBox(width: 12),
                        Text(
                          'ملاحظات مهمة',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.amber.shade700,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    Text(
                      '• قد يختلف التحويل بين التقويمات قليلاً حسب الطريقة الحسابية المستخدمة\n'
                          '• يتم حساب التاريخ الهجري حسب رؤية الهلال في المملكة العربية السعودية\n'
                          '• للتأكد من دقة التواريخ في المناسبات الدينية يرجى الرجوع للجهات المختصة',
                      style: TextStyle(
                        fontSize: 14,
                        color: AppColors.textSecondary,
                        height: 1.6,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}