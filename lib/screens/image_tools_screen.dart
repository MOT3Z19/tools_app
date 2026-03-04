import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:share_plus/share_plus.dart' show SharePlus, ShareParams;

import '../utils/colors.dart';
import '../widgets/ad_banner_widget.dart';

class ImageToolsScreen extends StatefulWidget {
  const ImageToolsScreen({super.key});

  @override
  State<ImageToolsScreen> createState() => _ImageToolsScreenState();
}

class _ImageToolsScreenState extends State<ImageToolsScreen> {
  final ImagePicker _picker = ImagePicker();
  static const Color _borderColor = Color(0xFFE4E7EC);
  static const Color _surfaceAltColor = Color(0xFFF3F4F6);

  File? selectedImage;
  img.Image? _originalImage;
  img.Image? processedImage;
  Uint8List? _originalPreviewBytes;
  Uint8List? _processedPreviewBytes;
  bool isProcessing = false;

  double brightness = 0;
  double contrast = 0;
  double saturation = 0;
  int rotation = 0;
  bool flipHorizontal = false;
  bool flipVertical = false;

  bool _compareMode = false;
  double _compareSlider = 0.5;
  int _exportQuality = 90;
  Timer? _filterDebounce;

  final List<_ExportProfile> _exportProfiles = const [
    _ExportProfile('Web', Icons.language, 70),
    _ExportProfile('Social', Icons.share, 82),
    _ExportProfile('High', Icons.high_quality, 95),
  ];

  @override
  void dispose() {
    _filterDebounce?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(
          'Image Pro Studio',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.w700),
        ),
        backgroundColor: AppColors.imageToolsColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (selectedImage != null) ...[
            IconButton(
              icon: const Icon(Icons.compare),
              onPressed: processedImage == null
                  ? null
                  : () => setState(() => _compareMode = !_compareMode),
              tooltip: 'قبل / بعد',
            ),
            IconButton(
              icon: const Icon(Icons.share),
              onPressed: _shareImage,
              tooltip: 'مشاركة',
            ),
            IconButton(
              icon: const Icon(Icons.save_alt),
              onPressed: _saveImage,
              tooltip: 'حفظ',
            ),
            IconButton(
              icon: const Icon(Icons.refresh),
              onPressed: _resetImage,
              tooltip: 'إعادة تعيين',
            ),
          ],
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: selectedImage == null
                ? _buildEmptyState()
                : _buildProfessionalEditor(),
          ),
          if (selectedImage != null)
            const AdBannerWidget(
              margin: EdgeInsets.symmetric(vertical: 4),
              showCloseButton: true,
            ),
        ],
      ),
      floatingActionButton: selectedImage == null
          ? _buildImagePickerButtons()
          : null,
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 24),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: 110,
              height: 110,
              decoration: BoxDecoration(
                color: AppColors.imageToolsColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: const Icon(
                Icons.auto_awesome,
                size: 58,
                color: AppColors.imageToolsColor,
              ),
            ),
            const SizedBox(height: 18),
            const Text(
              'استوديو الصور الاحترافي',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w800,
                color: AppColors.textPrimary,
              ),
            ),
            const SizedBox(height: 8),
            const Text(
              'تحسين تلقائي، مقارنة قبل/بعد، وتصدير ذكي بجودات جاهزة.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 14,
                color: AppColors.textSecondary,
                height: 1.5,
              ),
            ),
            const SizedBox(height: 26),
            _buildFeaturePills(),
          ],
        ),
      ),
    );
  }

  Widget _buildFeaturePills() {
    final items = [
      ('Smart Presets', Icons.tune),
      ('Before/After', Icons.compare_arrows),
      ('Quick Export', Icons.file_download),
    ];

    return Wrap(
      spacing: 10,
      runSpacing: 10,
      alignment: WrapAlignment.center,
      children: items
          .map(
            (item) => Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: _borderColor),
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(item.$2, size: 16, color: AppColors.imageToolsColor),
                  const SizedBox(width: 6),
                  Text(
                    item.$1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ),
          )
          .toList(),
    );
  }

  Widget _buildProfessionalEditor() {
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(14, 14, 14, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildImagePreviewCard(),
          const SizedBox(height: 14),
          _buildSmartPresetsSection(),
          const SizedBox(height: 14),
          _buildExportSection(),
          const SizedBox(height: 14),
          _buildEditingToolsCard(),
        ],
      ),
    );
  }

  Widget _buildImagePreviewCard() {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
            child: Row(
              children: [
                const Icon(
                  Icons.image,
                  size: 18,
                  color: AppColors.imageToolsColor,
                ),
                const SizedBox(width: 8),
                const Text(
                  'Preview',
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700),
                ),
                const Spacer(),
                Switch.adaptive(
                  value: _compareMode,
                  onChanged: processedImage == null
                      ? null
                      : (v) => setState(() => _compareMode = v),
                ),
                const Text('قبل/بعد', style: TextStyle(fontSize: 12)),
              ],
            ),
          ),
          Container(
            height: 320,
            width: double.infinity,
            margin: const EdgeInsets.fromLTRB(12, 0, 12, 12),
            decoration: BoxDecoration(
              color: Colors.black,
              borderRadius: BorderRadius.circular(14),
            ),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(14),
              child: isProcessing
                  ? const Center(child: CircularProgressIndicator())
                  : _buildPreviewImageWidget(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPreviewImageWidget() {
    if (selectedImage == null) {
      return const SizedBox.shrink();
    }

    if (!_compareMode || processedImage == null) {
      if (processedImage != null) {
        return _buildProcessedMemoryImage();
      }
      if (_originalPreviewBytes != null) {
        return Image.memory(_originalPreviewBytes!, fit: BoxFit.contain);
      }
      return Image.file(selectedImage!, fit: BoxFit.contain);
    }

    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        return GestureDetector(
          onHorizontalDragUpdate: (details) {
            final next = (_compareSlider + details.delta.dx / width).clamp(
              0.0,
              1.0,
            );
            setState(() => _compareSlider = next);
          },
          child: Stack(
            fit: StackFit.expand,
            children: [
              _buildOriginalPreviewImage(),
              ClipRect(
                clipper: _BeforeAfterClipper(_compareSlider),
                child: _buildProcessedMemoryImage(),
              ),
              Align(
                alignment: Alignment(_compareSlider * 2 - 1, 0),
                child: Container(
                  width: 3,
                  height: double.infinity,
                  color: Colors.white,
                ),
              ),
              Align(
                alignment: Alignment(_compareSlider * 2 - 1, 0),
                child: Container(
                  width: 34,
                  height: 34,
                  decoration: BoxDecoration(
                    color: Colors.white,
                    shape: BoxShape.circle,
                    border: Border.all(color: AppColors.imageToolsColor),
                  ),
                  child: const Icon(Icons.drag_indicator, size: 18),
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _buildOriginalPreviewImage() {
    if (_originalPreviewBytes != null) {
      return Image.memory(
        _originalPreviewBytes!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    }
    return Image.file(selectedImage!, fit: BoxFit.contain);
  }

  Widget _buildProcessedMemoryImage() {
    if (_processedPreviewBytes != null) {
      return Image.memory(
        _processedPreviewBytes!,
        fit: BoxFit.contain,
        gaplessPlayback: true,
      );
    }
    return Image.memory(
      Uint8List.fromList(img.encodeJpg(processedImage!)),
      fit: BoxFit.contain,
      gaplessPlayback: true,
    );
  }

  Widget _buildSmartPresetsSection() {
    final presets = [
      ('Portrait', Icons.face, 8.0, 12.0, 6.0),
      ('Document', Icons.description, 20.0, 35.0, -35.0),
      ('Social', Icons.photo_camera, 10.0, 15.0, 10.0),
      ('Night', Icons.nights_stay, 18.0, 10.0, -5.0),
    ];

    return _buildCardSection(
      title: 'Smart Presets',
      child: Wrap(
        spacing: 10,
        runSpacing: 10,
        children: presets
            .map(
              (p) => OutlinedButton.icon(
                onPressed: () => _applyPreset(
                  brightnessValue: p.$3,
                  contrastValue: p.$4,
                  saturationValue: p.$5,
                ),
                icon: Icon(p.$2, size: 18),
                label: Text(p.$1),
              ),
            )
            .toList(),
      ),
    );
  }

  Widget _buildExportSection() {
    return _buildCardSection(
      title: 'Quick Export',
      child: Row(
        children: _exportProfiles.map((profile) {
          final selected = profile.quality == _exportQuality;
          return Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4),
              child: InkWell(
                onTap: () => setState(() => _exportQuality = profile.quality),
                borderRadius: BorderRadius.circular(12),
                child: Container(
                  padding: const EdgeInsets.symmetric(vertical: 10),
                  decoration: BoxDecoration(
                    color: selected
                        ? AppColors.imageToolsColor.withValues(alpha: 0.12)
                        : _surfaceAltColor,
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(
                      color: selected
                          ? AppColors.imageToolsColor
                          : _borderColor,
                    ),
                  ),
                  child: Column(
                    children: [
                      Icon(
                        profile.icon,
                        size: 18,
                        color: AppColors.imageToolsColor,
                      ),
                      const SizedBox(height: 4),
                      Text(profile.label, style: const TextStyle(fontSize: 12)),
                      Text(
                        '${profile.quality}%',
                        style: const TextStyle(fontSize: 11),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          );
        }).toList(),
      ),
    );
  }

  Widget _buildEditingToolsCard() {
    return _buildCardSection(
      title: 'Advanced Controls',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _buildSliderTool(
            'السطوع',
            Icons.brightness_6,
            brightness,
            -100,
            100,
            (value) {
              setState(() => brightness = value);
              _queueFilterUpdate();
            },
          ),
          _buildSliderTool('التباين', Icons.contrast, contrast, -100, 100, (
            value,
          ) {
            setState(() => contrast = value);
            _queueFilterUpdate();
          }),
          _buildSliderTool('التشبع', Icons.color_lens, saturation, -100, 100, (
            value,
          ) {
            setState(() => saturation = value);
            _queueFilterUpdate();
          }),
          const SizedBox(height: 8),
          _buildSectionTitle('التحويلات'),
          _buildTransformButtons(),
          const SizedBox(height: 12),
          _buildSectionTitle('المرشحات'),
          _buildFilterButtons(),
          const SizedBox(height: 12),
          _buildSectionTitle('أدوات إضافية'),
          _buildAdditionalTools(),
        ],
      ),
    );
  }

  Widget _buildCardSection({required String title, required Widget child}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: _borderColor),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 15,
              fontWeight: FontWeight.w700,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          child,
        ],
      ),
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        title,
        style: const TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w700,
          color: AppColors.imageToolsColor,
        ),
      ),
    );
  }

  Widget _buildSliderTool(
    String label,
    IconData icon,
    double value,
    double min,
    double max,
    Function(double) onChanged,
  ) {
    return Card(
      margin: const EdgeInsets.only(bottom: 10),
      elevation: 0,
      color: _surfaceAltColor,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: Padding(
        padding: const EdgeInsets.all(10),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, color: AppColors.imageToolsColor, size: 18),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: const TextStyle(fontWeight: FontWeight.w600),
                ),
                const Spacer(),
                Text(
                  value.toStringAsFixed(0),
                  style: const TextStyle(fontWeight: FontWeight.w700),
                ),
              ],
            ),
            Slider(
              value: value,
              min: min,
              max: max,
              activeColor: AppColors.imageToolsColor,
              onChanged: onChanged,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildTransformButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildActionButton('يمين', Icons.rotate_right, () {
          setState(() => rotation = (rotation + 90) % 360);
          _queueFilterUpdate();
        }),
        _buildActionButton('يسار', Icons.rotate_left, () {
          setState(() => rotation = (rotation - 90) % 360);
          _queueFilterUpdate();
        }),
        _buildActionButton('قلب أفقي', Icons.flip, () {
          setState(() => flipHorizontal = !flipHorizontal);
          _queueFilterUpdate();
        }),
        _buildActionButton('قلب عمودي', Icons.flip_camera_android, () {
          setState(() => flipVertical = !flipVertical);
          _queueFilterUpdate();
        }),
      ],
    );
  }

  Widget _buildFilterButtons() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildFilterButton('رمادي', Icons.gradient, _applyGrayscale),
        _buildFilterButton('سيبيا', Icons.photo_filter, _applySepia),
        _buildFilterButton('عكس', Icons.invert_colors, _applyInvert),
        _buildFilterButton('ضبابي', Icons.blur_on, _applyBlur),
      ],
    );
  }

  Widget _buildAdditionalTools() {
    return Wrap(
      spacing: 10,
      runSpacing: 10,
      children: [
        _buildActionButton(
          'تغيير الحجم',
          Icons.photo_size_select_large,
          _showResizeDialog,
        ),
        _buildActionButton('اقتصاص', Icons.crop, _showCropDialog),
        _buildActionButton('ضغط', Icons.compress, _showCompressDialog),
      ],
    );
  }

  Widget _buildActionButton(
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.imageToolsColor.withValues(alpha: 0.12),
        foregroundColor: AppColors.imageToolsColor,
        elevation: 0,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }

  Widget _buildFilterButton(
    String label,
    IconData icon,
    VoidCallback onPressed,
  ) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.imageToolsColor,
        side: const BorderSide(color: AppColors.imageToolsColor),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
      ),
    );
  }

  Widget _buildImagePickerButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        FloatingActionButton.extended(
          heroTag: 'camera',
          onPressed: () => _pickImage(ImageSource.camera),
          backgroundColor: AppColors.imageToolsColor,
          icon: const Icon(Icons.camera_alt),
          label: const Text('التقاط'),
        ),
        const SizedBox(height: 12),
        FloatingActionButton.extended(
          heroTag: 'gallery',
          onPressed: () => _pickImage(ImageSource.gallery),
          backgroundColor: AppColors.imageToolsColor.withValues(alpha: 0.85),
          icon: const Icon(Icons.photo_library),
          label: const Text('المعرض'),
        ),
      ],
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          _showError('يرجى السماح بالوصول إلى الكاميرا');
          return;
        }
      }

      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 100,
      );
      if (image == null) return;

      setState(() {
        selectedImage = File(image.path);
        _resetFilters();
        _compareMode = false;
        _compareSlider = 0.5;
      });
      await _loadImage();
    } catch (_) {
      _showError('خطأ في اختيار الصورة');
    }
  }

  Future<void> _loadImage() async {
    if (selectedImage == null) return;

    setState(() => isProcessing = true);
    try {
      final bytes = await selectedImage!.readAsBytes();
      final decoded = img.decodeImage(bytes);
      if (!mounted) return;
      setState(() {
        _originalImage = decoded;
        processedImage = decoded == null ? null : img.Image.from(decoded);
        _originalPreviewBytes = decoded == null
            ? null
            : Uint8List.fromList(img.encodeJpg(decoded, quality: 90));
        _processedPreviewBytes = processedImage == null
            ? null
            : Uint8List.fromList(img.encodeJpg(processedImage!, quality: 90));
        isProcessing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isProcessing = false);
      _showError('خطأ في تحميل الصورة');
    }
  }

  void _queueFilterUpdate() {
    _filterDebounce?.cancel();
    _filterDebounce = Timer(const Duration(milliseconds: 110), _applyFilters);
  }

  Future<void> _applyFilters() async {
    if (_originalImage == null) return;

    setState(() => isProcessing = true);

    try {
      img.Image image = img.Image.from(_originalImage!);

      if (brightness != 0) {
        image = img.adjustColor(image, brightness: brightness / 100);
      }
      if (contrast != 0) {
        image = img.adjustColor(image, contrast: 1 + (contrast / 100));
      }
      if (saturation != 0) {
        image = img.adjustColor(image, saturation: 1 + (saturation / 100));
      }
      if (rotation != 0) {
        if (rotation == 90) {
          image = img.copyRotate(image, angle: 90);
        } else if (rotation == 180) {
          image = img.copyRotate(image, angle: 180);
        } else if (rotation == 270 || rotation == -90) {
          image = img.copyRotate(image, angle: 270);
        }
      }
      if (flipHorizontal) {
        image = img.flipHorizontal(image);
      }
      if (flipVertical) {
        image = img.flipVertical(image);
      }

      if (!mounted) return;
      setState(() {
        processedImage = image;
        _processedPreviewBytes = Uint8List.fromList(
          img.encodeJpg(image, quality: 90),
        );
        isProcessing = false;
      });
    } catch (_) {
      if (!mounted) return;
      setState(() => isProcessing = false);
      _showError('خطأ في تطبيق التعديلات');
    }
  }

  void _applyPreset({
    required double brightnessValue,
    required double contrastValue,
    required double saturationValue,
  }) {
    setState(() {
      brightness = brightnessValue;
      contrast = contrastValue;
      saturation = saturationValue;
    });
    _queueFilterUpdate();
    _showSuccess('تم تطبيق Preset');
  }

  void _applyGrayscale() {
    if (processedImage == null) return;
    setState(() {
      processedImage = img.grayscale(processedImage!);
      _processedPreviewBytes = Uint8List.fromList(
        img.encodeJpg(processedImage!, quality: 90),
      );
    });
  }

  void _applySepia() {
    if (processedImage == null) return;
    setState(() {
      processedImage = img.sepia(processedImage!);
      _processedPreviewBytes = Uint8List.fromList(
        img.encodeJpg(processedImage!, quality: 90),
      );
    });
  }

  void _applyInvert() {
    if (processedImage == null) return;
    setState(() {
      processedImage = img.invert(processedImage!);
      _processedPreviewBytes = Uint8List.fromList(
        img.encodeJpg(processedImage!, quality: 90),
      );
    });
  }

  void _applyBlur() {
    if (processedImage == null) return;
    setState(() => isProcessing = true);
    Future.delayed(Duration.zero, () {
      if (!mounted || processedImage == null) return;
      setState(() {
        processedImage = img.gaussianBlur(processedImage!, radius: 5);
        _processedPreviewBytes = Uint8List.fromList(
          img.encodeJpg(processedImage!, quality: 90),
        );
        isProcessing = false;
      });
    });
  }

  void _showResizeDialog() {
    _showInfoDialog(
      'تغيير الحجم',
      'النسخة القادمة ستدعم المقاسات الجاهزة للسوشيال.',
    );
  }

  void _showCropDialog() {
    _showInfoDialog(
      'اقتصاص الصورة',
      'سيتم دعم الاقتصاص الذكي بنسبة أبعاد جاهزة قريبًا.',
    );
  }

  void _showCompressDialog() {
    _showInfoDialog(
      'ضغط الصورة',
      'اختر Profile التصدير بالأعلى للتحكم بجودة وحجم الملف.',
    );
  }

  void _showInfoDialog(String title, String message) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('حسناً'),
          ),
        ],
      ),
    );
  }

  Future<void> _saveImage() async {
    if (processedImage == null) return;

    try {
      final directory = await getApplicationDocumentsDirectory();
      final path =
          '${directory.path}/edited_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = File(path);
      await file.writeAsBytes(
        img.encodeJpg(processedImage!, quality: _exportQuality),
      );
      _showSuccess('تم حفظ الصورة ($_exportQuality%)');
    } catch (_) {
      _showError('خطأ في حفظ الصورة');
    }
  }

  Future<void> _shareImage() async {
    if (processedImage == null) return;

    try {
      final directory = await getTemporaryDirectory();
      final path =
          '${directory.path}/share_${DateTime.now().millisecondsSinceEpoch}.jpg';
      final file = File(path);
      await file.writeAsBytes(
        img.encodeJpg(processedImage!, quality: _exportQuality),
      );
      await SharePlus.instance.share(
        ShareParams(files: [XFile(path)], text: 'صورة معدلة'),
      );
    } catch (_) {
      _showError('خطأ في مشاركة الصورة');
    }
  }

  void _resetImage() {
    setState(() {
      _resetFilters();
      _compareMode = false;
      _compareSlider = 0.5;
      processedImage = _originalImage == null
          ? null
          : img.Image.from(_originalImage!);
      _processedPreviewBytes = processedImage == null
          ? null
          : Uint8List.fromList(img.encodeJpg(processedImage!, quality: 90));
    });
  }

  void _resetFilters() {
    brightness = 0;
    contrast = 0;
    saturation = 0;
    rotation = 0;
    flipHorizontal = false;
    flipVertical = false;
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
      ),
    );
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
}

class _BeforeAfterClipper extends CustomClipper<Rect> {
  final double factor;

  _BeforeAfterClipper(this.factor);

  @override
  Rect getClip(Size size) {
    return Rect.fromLTWH(0, 0, size.width * factor, size.height);
  }

  @override
  bool shouldReclip(covariant _BeforeAfterClipper oldClipper) {
    return oldClipper.factor != factor;
  }
}

class _ExportProfile {
  final String label;
  final IconData icon;
  final int quality;

  const _ExportProfile(this.label, this.icon, this.quality);
}
