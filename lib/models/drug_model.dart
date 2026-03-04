class Drug {
  final int id;
  final String genericNameAr;
  final String genericNameEn;
  final List<String> brandsAr;
  final String categoryAr;
  final String subCategoryAr;
  final List<String> usesAr;
  final Map<String, dynamic> dosageAr;
  final List<String> sideEffectsAr;
  final List<String> warningsAr;
  final String pregnancyCategory;
  final String mechanismAr;
  final String storageAr;

  Drug({
    required this.id,
    required this.genericNameAr,
    required this.genericNameEn,
    required this.brandsAr,
    required this.categoryAr,
    required this.subCategoryAr,
    required this.usesAr,
    required this.dosageAr,
    required this.sideEffectsAr,
    required this.warningsAr,
    required this.pregnancyCategory,
    required this.mechanismAr,
    required this.storageAr,
  });

  factory Drug.fromJson(Map<String, dynamic> json) {
    return Drug(
      id: json['id'],
      genericNameAr: json['generic_name_ar'],
      genericNameEn: json['generic_name_en'],
      brandsAr: List<String>.from(json['brands_ar']),
      categoryAr: json['category_ar'],
      subCategoryAr: json['sub_category_ar'],
      usesAr: List<String>.from(json['uses_ar']),
      dosageAr: Map<String, dynamic>.from(json['dosage_ar']),
      sideEffectsAr: List<String>.from(json['side_effects_ar']),
      warningsAr: List<String>.from(json['warnings_ar']),
      pregnancyCategory: json['pregnancy_category'],
      mechanismAr: json['mechanism_ar'],
      storageAr: json['storage_ar'],
    );
  }
}