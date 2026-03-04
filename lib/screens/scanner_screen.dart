import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:image_cropper/image_cropper.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:printing/printing.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../../utils/colors.dart';
import '../../widgets/ad_banner_widget.dart';

class ScannerScreen extends StatefulWidget {
  const ScannerScreen({super.key});

  @override
  State<ScannerScreen> createState() => _ScannerScreenState();
}

class _ScannerScreenState extends State<ScannerScreen> {
  final ImagePicker _picker = ImagePicker();
  List<File> scannedImages = [];
  bool isProcessing = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ماسح المستندات',
            style: TextStyle(color: Colors.white)),
        backgroundColor: AppColors.scannerColor,
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          if (scannedImages.isNotEmpty)
            IconButton(
              icon: const Icon(Icons.delete_sweep),
              onPressed: _clearAll,
              tooltip: 'حذف الكل',
            ),
        ],
      ),
      body: Column(
        children: [
          Expanded(
            child: scannedImages.isEmpty
                ? _buildEmptyState()
                : _buildImageGrid(),
          ),
        ],
      ),
      floatingActionButton: _buildFloatingButtons(),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.document_scanner,
            size: 100,
            color: AppColors.scannerColor.withOpacity(0.5),
          ),
          const SizedBox(height: 20),
          Text(
            'لا توجد مستندات ممسوحة',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 10),
          Text(
            'اضغط على الكاميرا أو المعرض للبدء',
            style: TextStyle(
              fontSize: 16,
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildImageGrid() {
    return GridView.builder(
      padding: const EdgeInsets.all(16),
      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: 2,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.7,
      ),
      itemCount: scannedImages.length,
      itemBuilder: (context, index) {
        return _buildImageCard(scannedImages[index], index);
      },
    );
  }

  Widget _buildImageCard(File image, int index) {
    return Card(
      elevation: 4,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Image.file(
              image,
              fit: BoxFit.cover,
            ),
          ),
          Positioned(
            top: 8,
            right: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(12),
              ),
              child: Text(
                '${index + 1}',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          ),
          Positioned(
            bottom: 0,
            left: 0,
            right: 0,
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.bottomCenter,
                  end: Alignment.topCenter,
                  colors: [
                    Colors.black.withOpacity(0.7),
                    Colors.transparent,
                  ],
                ),
                borderRadius: const BorderRadius.only(
                  bottomLeft: Radius.circular(12),
                  bottomRight: Radius.circular(12),
                ),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                children: [
                  IconButton(
                    icon: const Icon(Icons.crop, color: Colors.white),
                    onPressed: () => _cropImage(index),
                    tooltip: 'قص',
                  ),
                  IconButton(
                    icon: const Icon(Icons.delete, color: Colors.white),
                    onPressed: () => _deleteImage(index),
                    tooltip: 'حذف',
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFloatingButtons() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        if (scannedImages.isNotEmpty) ...[
          FloatingActionButton(
            heroTag: 'pdf',
            onPressed: _generatePDF,
            backgroundColor: Colors.red,
            child: const Icon(Icons.picture_as_pdf),
            tooltip: 'تصدير PDF',
          ),
          const SizedBox(height: 12),
        ],
        FloatingActionButton(
          heroTag: 'camera',
          onPressed: () => _pickImage(ImageSource.camera),
          backgroundColor: AppColors.scannerColor,
          child: const Icon(Icons.camera_alt),
          tooltip: 'التقاط صورة',
        ),
        const SizedBox(height: 12),
        FloatingActionButton(
          heroTag: 'gallery',
          onPressed: () => _pickImage(ImageSource.gallery),
          backgroundColor: AppColors.scannerColor.withOpacity(0.8),
          child: const Icon(Icons.photo_library),
          tooltip: 'من المعرض',
        ),
      ],
    );
  }

  Future<void> _pickImage(ImageSource source) async {
    try {
      // طلب الصلاحيات
      if (source == ImageSource.camera) {
        final status = await Permission.camera.request();
        if (!status.isGranted) {
          _showError('يرجى السماح بالوصول إلى الكاميرا');
          return;
        }
      }

      setState(() => isProcessing = true);

      final XFile? image = await _picker.pickImage(
        source: source,
        imageQuality: 100, // جودة عالية
        preferredCameraDevice: CameraDevice.rear,
      );

      if (image != null) {
        File imageFile = File(image.path);

        // عرض خيار القص
        final croppedFile = await _cropImage(null, imageFile);

        if (croppedFile != null) {
          setState(() {
            scannedImages.add(croppedFile);
          });

          _showSuccess('تم إضافة المستند بنجاح');
        }
      }
    } catch (e) {
      _showError('خطأ في التقاط الصورة: $e');
    } finally {
      setState(() => isProcessing = false);
    }
  }

  Future<File?> _cropImage(int? index, [File? imageFile]) async {
    try {
      File? fileToProcess = imageFile ?? (index != null ? scannedImages[index] : null);

      if (fileToProcess == null) return null;

      final croppedFile = await ImageCropper().cropImage(
        sourcePath: fileToProcess.path,
        uiSettings: [
          AndroidUiSettings(
            toolbarTitle: 'قص المستند',
            toolbarColor: AppColors.scannerColor,
            toolbarWidgetColor: Colors.white,
            initAspectRatio: CropAspectRatioPreset.original,
            lockAspectRatio: false,
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
            ],
          ),
          IOSUiSettings(
            title: 'قص المستند',
            aspectRatioPresets: [
              CropAspectRatioPreset.square,
              CropAspectRatioPreset.ratio3x2,
              CropAspectRatioPreset.original,
              CropAspectRatioPreset.ratio4x3,
              CropAspectRatioPreset.ratio16x9,
            ],
          ),
        ],
      );

      if (croppedFile != null) {
        File newFile = File(croppedFile.path);

        if (index != null) {
          setState(() {
            scannedImages[index] = newFile;
          });
          _showSuccess('تم تحديث المستند');
        }

        return newFile;
      }

      return imageFile;
    } catch (e) {
      _showError('خطأ في قص الصورة');
      return null;
    }
  }

  void _deleteImage(int index) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل تريد حذف هذا المستند؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                scannedImages.removeAt(index);
              });
              Navigator.pop(context);
              _showSuccess('تم حذف المستند');
            },
            child: const Text('حذف', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _clearAll() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الحذف'),
        content: const Text('هل تريد حذف جميع المستندات؟'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () {
              setState(() {
                scannedImages.clear();
              });
              Navigator.pop(context);
              _showSuccess('تم حذف جميع المستندات');
            },
            child: const Text('حذف الكل', style: TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  Future<void> _generatePDF() async {
    if (scannedImages.isEmpty) return;

    try {
      setState(() => isProcessing = true);

      final pdf = pw.Document();

      for (var imageFile in scannedImages) {
        final image = pw.MemoryImage(imageFile.readAsBytesSync());

        pdf.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            build: (pw.Context context) {
              return pw.Center(
                child: pw.Image(image, fit: pw.BoxFit.contain),
              );
            },
          ),
        );
      }

      // عرض معاينة وخيارات الحفظ/المشاركة
      await Printing.layoutPdf(
        onLayout: (PdfPageFormat format) async => pdf.save(),
        name: 'مستند_${DateTime.now().millisecondsSinceEpoch}.pdf',
      );

      _showSuccess('تم إنشاء ملف PDF بنجاح');
    } catch (e) {
      _showError('خطأ في إنشاء PDF: $e');
    } finally {
      setState(() => isProcessing = false);
    }
  }

  void _showSuccess(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 2),
      ),
    );
  }

  void _showError(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red,
        behavior: SnackBarBehavior.floating,
        duration: const Duration(seconds: 3),
      ),
    );
  }
}