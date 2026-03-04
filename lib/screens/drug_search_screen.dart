import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../models/drug_model.dart';

class DrugSearchScreen extends StatefulWidget {
  const DrugSearchScreen({super.key});

  @override
  State<DrugSearchScreen> createState() => _DrugSearchScreenState();
}

class _DrugSearchScreenState extends State<DrugSearchScreen> {
  static const String _favKey = 'drug_favorites';
  static const String _recentKey = 'drug_recent';

  final TextEditingController searchController = TextEditingController();

  List<Drug> allDrugs = [];
  List<Drug> filteredDrugs = [];
  List<String> categories = ['الكل'];

  Set<int> favoriteIds = <int>{};
  List<int> recentIds = <int>[];

  Drug? selectedDrug;
  Drug? compareDrug;

  bool isLoading = false;
  bool isSearching = false;
  bool compareMode = false;

  String activeCategory = 'الكل';
  _DrugTab activeTab = _DrugTab.all;

  @override
  void initState() {
    super.initState();
    _initScreen();
  }

  Future<void> _initScreen() async {
    await _loadPrefs();
    await _loadDrugsFromJson();
  }

  Future<void> _loadPrefs() async {
    final prefs = await SharedPreferences.getInstance();
    final fav = prefs.getStringList(_favKey) ?? <String>[];
    final recent = prefs.getStringList(_recentKey) ?? <String>[];

    favoriteIds = fav.map((e) => int.tryParse(e)).whereType<int>().toSet();
    recentIds = recent.map((e) => int.tryParse(e)).whereType<int>().toList();
  }

  Future<void> _savePrefs() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setStringList(_favKey, favoriteIds.map((e) => '$e').toList());
    await prefs.setStringList(_recentKey, recentIds.map((e) => '$e').toList());
  }

  Future<void> _loadDrugsFromJson() async {
    setState(() => isLoading = true);
    try {
      final jsonString = await rootBundle.loadString('assets/data/drugs.json');
      final jsonData = json.decode(jsonString);
      final List<dynamic> drugsRaw = jsonData['drugs'] ?? <dynamic>[];

      final loaded = drugsRaw.map((e) => Drug.fromJson(e)).toList();
      final cats =
          loaded
              .map((e) => e.categoryAr)
              .toSet()
              .where((e) => e.trim().isNotEmpty)
              .toList()
            ..sort();

      setState(() {
        allDrugs = loaded;
        categories = ['الكل', ...cats];
        filteredDrugs = loaded;
        isLoading = false;
      });
      _applyFilters();
    } catch (_) {
      setState(() => isLoading = false);
      _showSnackBar('تعذر تحميل بيانات الأدوية');
    }
  }

  void _toggleFavorite(Drug drug) {
    setState(() {
      if (favoriteIds.contains(drug.id)) {
        favoriteIds.remove(drug.id);
      } else {
        favoriteIds.add(drug.id);
      }
    });
    _savePrefs();
    _applyFilters();
  }

  void _pushRecent(Drug drug) {
    recentIds.remove(drug.id);
    recentIds.insert(0, drug.id);
    if (recentIds.length > 30) {
      recentIds = recentIds.take(30).toList();
    }
    _savePrefs();
  }

  void _onSelectDrug(Drug drug) {
    _pushRecent(drug);
    setState(() {
      selectedDrug = drug;
      if (compareDrug?.id == drug.id) compareDrug = null;
    });
  }

  void _clearSelection() {
    setState(() {
      selectedDrug = null;
      compareDrug = null;
      compareMode = false;
    });
  }

  String _normalizeText(String text) {
    return text
        .toLowerCase()
        .replaceAll(RegExp(r'[ًٌٍَُِّْـ]'), '')
        .replaceAll('أ', 'ا')
        .replaceAll('إ', 'ا')
        .replaceAll('آ', 'ا')
        .replaceAll('ة', 'ه')
        .replaceAll('ى', 'ي')
        .trim();
  }

  int _levenshtein(String s, String t) {
    if (s == t) return 0;
    if (s.isEmpty) return t.length;
    if (t.isEmpty) return s.length;

    final m = s.length;
    final n = t.length;
    final dp = List.generate(m + 1, (_) => List<int>.filled(n + 1, 0));
    for (int i = 0; i <= m; i++) {
      dp[i][0] = i;
    }
    for (int j = 0; j <= n; j++) {
      dp[0][j] = j;
    }

    for (int i = 1; i <= m; i++) {
      for (int j = 1; j <= n; j++) {
        final cost = s[i - 1] == t[j - 1] ? 0 : 1;
        dp[i][j] = [
          dp[i - 1][j] + 1,
          dp[i][j - 1] + 1,
          dp[i - 1][j - 1] + cost,
        ].reduce((a, b) => a < b ? a : b);
      }
    }
    return dp[m][n];
  }

  int _scoreDrug(Drug drug, String query) {
    final q = _normalizeText(query);
    final ar = _normalizeText(drug.genericNameAr);
    final en = _normalizeText(drug.genericNameEn);
    final brands = drug.brandsAr.map(_normalizeText).toList();

    if (ar == q || en == q || brands.contains(q)) {
      return 200;
    }
    if (ar.startsWith(q) ||
        en.startsWith(q) ||
        brands.any((b) => b.startsWith(q))) {
      return 140;
    }
    if (ar.contains(q) || en.contains(q) || brands.any((b) => b.contains(q))) {
      return 100;
    }

    final distances = <int>[
      _levenshtein(ar, q),
      _levenshtein(en, q),
      ...brands.take(2).map((b) => _levenshtein(b, q)),
    ];
    final best = distances.reduce((a, b) => a < b ? a : b);

    if (best <= 1) {
      return 80;
    }
    if (best == 2) {
      return 50;
    }
    return 0;
  }

  void _applyFilters() {
    final query = searchController.text.trim();
    final searching = query.isNotEmpty;

    Iterable<Drug> base = allDrugs;
    if (activeTab == _DrugTab.favorites) {
      base = base.where((d) => favoriteIds.contains(d.id));
    } else if (activeTab == _DrugTab.recent) {
      final map = {for (final d in allDrugs) d.id: d};
      base = recentIds.map((id) => map[id]).whereType<Drug>();
    }

    if (activeCategory != 'الكل') {
      base = base.where((d) => d.categoryAr == activeCategory);
    }

    List<Drug> result;
    if (!searching) {
      result = base.toList();
    } else {
      result = base.where((d) => _scoreDrug(d, query) > 0).toList()
        ..sort((a, b) => _scoreDrug(b, query).compareTo(_scoreDrug(a, query)));
    }

    setState(() {
      isSearching = searching;
      filteredDrugs = result;
    });
  }

  List<String> _searchSuggestions() {
    final q = searchController.text.trim();
    if (q.isEmpty) return const [];
    final nq = _normalizeText(q);

    final suggestions = <String>{};
    for (final d in allDrugs) {
      final ar = _normalizeText(d.genericNameAr);
      final en = _normalizeText(d.genericNameEn);
      if (ar.startsWith(nq) || en.startsWith(nq)) {
        suggestions.add(d.genericNameAr);
      }
      for (final b in d.brandsAr) {
        if (_normalizeText(b).startsWith(nq)) {
          suggestions.add(b);
        }
      }
      if (suggestions.length >= 8) break;
    }
    return suggestions.toList();
  }

  List<Drug> _alternativesFor(Drug drug) {
    return allDrugs
        .where((d) => d.id != drug.id && d.categoryAr == drug.categoryAr)
        .take(5)
        .toList();
  }

  Widget _buildSearchBar() {
    final suggestions = _searchSuggestions();
    return Padding(
      padding: const EdgeInsets.fromLTRB(12, 12, 12, 8),
      child: Column(
        children: [
          TextField(
            controller: searchController,
            onChanged: (_) => _applyFilters(),
            decoration: InputDecoration(
              hintText: 'ابحث: اسم تجاري / علمي / مادة فعالة',
              prefixIcon: const Icon(Icons.search),
              suffixIcon: searchController.text.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear),
                      onPressed: () {
                        searchController.clear();
                        _applyFilters();
                      },
                    )
                  : null,
              filled: true,
              fillColor: Colors.white,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(16),
                borderSide: BorderSide.none,
              ),
            ),
          ),
          if (suggestions.isNotEmpty)
            Container(
              width: double.infinity,
              margin: const EdgeInsets.only(top: 8),
              child: Wrap(
                spacing: 6,
                runSpacing: 6,
                children: suggestions
                    .take(6)
                    .map(
                      (s) => ActionChip(
                        label: Text(s, style: const TextStyle(fontSize: 12)),
                        onPressed: () {
                          searchController.text = s;
                          _applyFilters();
                        },
                      ),
                    )
                    .toList(),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildTopFilters() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 12),
      child: Column(
        children: [
          Row(
            children: [
              _buildTabChip('الكل', _DrugTab.all),
              const SizedBox(width: 8),
              _buildTabChip('المفضلة', _DrugTab.favorites),
              const SizedBox(width: 8),
              _buildTabChip('الأخيرة', _DrugTab.recent),
            ],
          ),
          const SizedBox(height: 8),
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: categories
                  .map(
                    (c) => Padding(
                      padding: const EdgeInsets.only(left: 6),
                      child: ChoiceChip(
                        selected: activeCategory == c,
                        label: Text(c),
                        onSelected: (_) {
                          setState(() => activeCategory = c);
                          _applyFilters();
                        },
                      ),
                    ),
                  )
                  .toList(),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTabChip(String label, _DrugTab tab) {
    final selected = activeTab == tab;
    return ChoiceChip(
      selected: selected,
      label: Text(label),
      onSelected: (_) {
        setState(() => activeTab = tab);
        _applyFilters();
      },
    );
  }

  Widget _buildDrugCard(Drug drug) {
    final isFav = favoriteIds.contains(drug.id);
    return Card(
      elevation: 0.8,
      margin: const EdgeInsets.symmetric(vertical: 5, horizontal: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      child: ListTile(
        leading: Container(
          width: 42,
          height: 42,
          decoration: BoxDecoration(
            color: Colors.blue.shade50,
            borderRadius: BorderRadius.circular(10),
          ),
          child: const Icon(Icons.medication, color: Colors.blue),
        ),
        title: Text(
          drug.genericNameAr,
          style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const SizedBox(height: 3),
            Text(
              drug.genericNameEn,
              style: const TextStyle(fontSize: 12, color: Colors.grey),
            ),
            const SizedBox(height: 3),
            Text(
              '${drug.categoryAr} • ${drug.subCategoryAr}',
              style: const TextStyle(fontSize: 11),
            ),
          ],
        ),
        trailing: IconButton(
          icon: Icon(
            isFav ? Icons.star : Icons.star_border,
            color: isFav ? Colors.amber : Colors.grey,
          ),
          onPressed: () => _toggleFavorite(drug),
        ),
        onTap: () => _onSelectDrug(drug),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 3),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 115,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w700,
                color: Colors.blueGrey,
              ),
            ),
          ),
          Expanded(child: Text(value)),
        ],
      ),
    );
  }

  Widget _buildSafetyBlock(Drug drug) {
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF7ED),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFB45309)),
              SizedBox(width: 6),
              Text(
                'معلومات السلامة',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
            ],
          ),
          const SizedBox(height: 8),
          ...drug.warningsAr
              .take(3)
              .map(
                (w) => Padding(
                  padding: const EdgeInsets.only(bottom: 4),
                  child: Text('• $w'),
                ),
              ),
          const SizedBox(height: 6),
          const Text(
            'تنبيه: المعلومات إرشادية ولا تغني عن استشارة الطبيب أو الصيدلي.',
            style: TextStyle(fontSize: 12, color: Colors.red),
          ),
        ],
      ),
    );
  }

  Widget _buildDrugCompareCard(Drug base, Drug target) {
    final baseDose = (base.dosageAr['adults'] ?? '-').toString();
    final targetDose = (target.dosageAr['adults'] ?? '-').toString();
    return Container(
      margin: const EdgeInsets.only(top: 10),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.blue.shade100),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'مقارنة سريعة',
            style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 10),
          _buildCompareRow('الاسم', base.genericNameAr, target.genericNameAr),
          _buildCompareRow('التصنيف', base.categoryAr, target.categoryAr),
          _buildCompareRow('جرعة البالغين', baseDose, targetDose),
          _buildCompareRow(
            'الحمل',
            base.pregnancyCategory,
            target.pregnancyCategory,
          ),
        ],
      ),
    );
  }

  Widget _buildCompareRow(String label, String left, String right) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        children: [
          SizedBox(
            width: 90,
            child: Text(
              label,
              style: const TextStyle(fontWeight: FontWeight.w700),
            ),
          ),
          Expanded(
            child: Text(left, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
          const SizedBox(width: 8),
          const Icon(Icons.compare_arrows, size: 16, color: Colors.grey),
          const SizedBox(width: 8),
          Expanded(
            child: Text(right, maxLines: 2, overflow: TextOverflow.ellipsis),
          ),
        ],
      ),
    );
  }

  Widget _buildDrugDetails() {
    final drug = selectedDrug;
    if (drug == null) return const SizedBox.shrink();

    final alternatives = _alternativesFor(drug);
    final isFav = favoriteIds.contains(drug.id);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(14),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              IconButton(
                onPressed: _clearSelection,
                icon: const Icon(Icons.arrow_back),
              ),
              const SizedBox(width: 4),
              const Text(
                'تفاصيل الدواء',
                style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
              ),
              const Spacer(),
              IconButton(
                onPressed: () => _toggleFavorite(drug),
                icon: Icon(
                  isFav ? Icons.star : Icons.star_border,
                  color: isFav ? Colors.amber : Colors.grey,
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  drug.genericNameAr,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  drug.genericNameEn,
                  style: const TextStyle(color: Colors.grey),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 6,
                  runSpacing: 6,
                  children: drug.brandsAr
                      .take(4)
                      .map(
                        (b) => Chip(
                          label: Text(b),
                          backgroundColor: Colors.green.shade50,
                        ),
                      )
                      .toList(),
                ),
                const Divider(height: 20),
                _buildInfoRow(
                  'التصنيف',
                  '${drug.categoryAr} - ${drug.subCategoryAr}',
                ),
                _buildInfoRow('فئة الحمل', drug.pregnancyCategory),
                _buildInfoRow(
                  'الجرعة (بالغين)',
                  (drug.dosageAr['adults'] ?? '-').toString(),
                ),
                _buildInfoRow('التخزين', drug.storageAr),
              ],
            ),
          ),
          _buildSafetyBlock(drug),
          const SizedBox(height: 10),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey.shade300),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text(
                  'الاستخدامات',
                  style: TextStyle(fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 8),
                ...drug.usesAr
                    .take(6)
                    .map(
                      (u) => Padding(
                        padding: const EdgeInsets.only(bottom: 4),
                        child: Text('• $u'),
                      ),
                    ),
              ],
            ),
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: alternatives.isEmpty
                      ? null
                      : () {
                          setState(() {
                            compareMode = true;
                            compareDrug = alternatives.first;
                          });
                        },
                  icon: const Icon(Icons.compare_arrows),
                  label: const Text('مقارنة'),
                ),
              ),
            ],
          ),
          if (compareMode && compareDrug != null) ...[
            const SizedBox(height: 10),
            DropdownButtonFormField<int>(
              initialValue: compareDrug!.id,
              decoration: const InputDecoration(
                labelText: 'اختر دواء للمقارنة',
              ),
              items: alternatives
                  .map(
                    (d) => DropdownMenuItem(
                      value: d.id,
                      child: Text(d.genericNameAr),
                    ),
                  )
                  .toList(),
              onChanged: (id) {
                if (id == null) return;
                setState(() {
                  compareDrug = alternatives.firstWhere((d) => d.id == id);
                });
              },
            ),
            _buildDrugCompareCard(drug, compareDrug!),
          ],
          if (alternatives.isNotEmpty) ...[
            const SizedBox(height: 10),
            const Text(
              'بدائل من نفس الفئة',
              style: TextStyle(fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 6),
            Wrap(
              spacing: 6,
              runSpacing: 6,
              children: alternatives
                  .map(
                    (d) => ActionChip(
                      label: Text(d.genericNameAr),
                      onPressed: () => _onSelectDrug(d),
                    ),
                  )
                  .toList(),
            ),
          ],
          const SizedBox(height: 24),
        ],
      ),
    );
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message), behavior: SnackBarBehavior.floating),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'دليل الأدوية الطبية',
          style: TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: true,
        backgroundColor: Colors.blue.shade700,
      ),
      body: Column(
        children: [
          _buildSearchBar(),
          if (selectedDrug == null) _buildTopFilters(),
          const SizedBox(height: 6),
          if (selectedDrug == null)
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: Row(
                children: [
                  Text(
                    isSearching
                        ? '${filteredDrugs.length} نتيجة'
                        : '${filteredDrugs.length} دواء',
                    style: const TextStyle(color: Colors.grey),
                  ),
                ],
              ),
            ),
          const SizedBox(height: 6),
          Expanded(
            child: isLoading
                ? const Center(child: CircularProgressIndicator())
                : selectedDrug != null
                ? _buildDrugDetails()
                : filteredDrugs.isEmpty
                ? const Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.search_off, size: 60, color: Colors.grey),
                        SizedBox(height: 10),
                        Text('لا توجد نتائج مطابقة'),
                      ],
                    ),
                  )
                : ListView.builder(
                    itemCount: filteredDrugs.length,
                    itemBuilder: (context, index) =>
                        _buildDrugCard(filteredDrugs[index]),
                  ),
          ),
        ],
      ),
    );
  }

  @override
  void dispose() {
    searchController.dispose();
    super.dispose();
  }
}

enum _DrugTab { all, favorites, recent }
