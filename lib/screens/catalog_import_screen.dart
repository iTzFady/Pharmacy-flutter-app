import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pharmacy/constants/app_constants.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/widgets/app_background.dart';

class CatalogImportScreen extends StatefulWidget {
  const CatalogImportScreen({super.key});

  @override
  State<CatalogImportScreen> createState() => _CatalogImportScreenState();
}

class _CatalogImportScreenState extends State<CatalogImportScreen> {
  bool _loading = true;
  bool _importing = false;
  String? _error;
  String _note = '';
  List<Medicine> _catalog = const [];
  int? _lastImported;

  @override
  void initState() {
    super.initState();
    _loadCatalog();
  }

  Future<void> _loadCatalog() async {
    try {
      final raw = await rootBundle.loadString(AppConstants.egyptianCatalogAsset);
      final decoded = jsonDecode(raw);
      final list = decoded is Map ? decoded['medicines'] : decoded;
      final note = decoded is Map ? (decoded['note']?.toString() ?? '') : '';
      if (list is! List) {
        throw const FormatException('ملف الكتالوج غير صالح.');
      }
      final today = DateFormat('dd/MM/yyyy').format(DateTime.now());
      final items = <Medicine>[];
      for (final item in list) {
        if (item is! Map) continue;
        final medicine = Medicine.fromMap(Map<String, dynamic>.from(item));
        if (medicine.name.trim().isEmpty) continue;
        items.add(medicine.copyWith(entryDate: medicine.entryDate.isEmpty ? today : medicine.entryDate));
      }
      if (!mounted) return;
      setState(() {
        _catalog = items;
        _note = note;
        _loading = false;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = 'تعذر تحميل كتالوج الأدوية من التطبيق.';
        _loading = false;
      });
    }
  }

  Future<void> _import() async {
    if (_importing || _catalog.isEmpty) return;
    setState(() {
      _importing = true;
      _lastImported = null;
    });
    try {
      final count = await PharmacyService.instance.importMedicines(
        _catalog,
        source: 'الكتالوج المصري (بداية)',
      );
      if (!mounted) return;
      setState(() {
        _importing = false;
        _lastImported = count;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(count == 0 ? 'كل أدوية الكتالوج موجودة بالفعل.' : 'تم استيراد $count دواء جديد.'),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _importing = false);
      final message = e is StateError ? e.message : 'تعذر استيراد الكتالوج. تحقق من الاتصال والصلاحيات.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('استيراد كتالوج الأدوية')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Container(
                  padding: const EdgeInsets.all(18),
                  decoration: BoxDecoration(
                    color: palette.card,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(color: palette.border),
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: palette.primarySoft,
                              borderRadius: BorderRadius.circular(12),
                            ),
                            child: const Icon(Icons.download_rounded, color: AppColors.primary),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'كتالوج أدوية شائعة في مصر',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                                ),
                                const SizedBox(height: 2),
                                Text(
                                  'يتم إضافة الأصناف غير الموجودة فقط حسب الكود أو الاسم.',
                                  style: TextStyle(color: palette.muted, fontSize: 13),
                                ),
                              ],
                            ),
                          ),
                        ],
                      ),
                      if (_note.isNotEmpty) ...[
                        const SizedBox(height: 12),
                        Container(
                          width: double.infinity,
                          padding: const EdgeInsets.all(12),
                          decoration: BoxDecoration(
                            color: palette.warningSoft,
                            borderRadius: BorderRadius.circular(12),
                            border: Border.all(color: AppColors.warning.withValues(alpha: 0.25)),
                          ),
                          child: Text(
                            _note,
                            style: TextStyle(color: palette.text, fontSize: 12, height: 1.5),
                          ),
                        ),
                      ],
                      const SizedBox(height: 14),
                      if (_loading)
                        const Center(child: Padding(padding: EdgeInsets.all(20), child: CircularProgressIndicator()))
                      else if (_error != null)
                        Text(_error!, style: const TextStyle(color: AppColors.danger))
                      else ...[
                        Text(
                          'عدد الأصناف في الكتالوج: ${_catalog.length}'
                          '${_lastImported == null ? '' : ' • تم استيراد ${_lastImported!} صنف'}',
                          style: TextStyle(color: palette.text, fontWeight: FontWeight.w700),
                        ),
                        const SizedBox(height: 12),
                        SizedBox(
                          width: double.infinity,
                          child: ElevatedButton.icon(
                            onPressed: _importing ? null : _import,
                            icon: _importing
                                ? const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                  )
                                : const Icon(Icons.cloud_upload_outlined),
                            label: Text(_importing ? 'جارٍ الاستيراد...' : 'استيراد إلى Firestore'),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                if (_catalog.isNotEmpty)
                  ..._catalog.map(
                    (medicine) => Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: palette.card,
                          borderRadius: BorderRadius.circular(14),
                          border: Border.all(color: palette.border),
                        ),
                        child: Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    medicine.name,
                                    style: TextStyle(fontWeight: FontWeight.w700, color: palette.text),
                                  ),
                                  const SizedBox(height: 2),
                                  Text(
                                    '${medicine.api} • ${medicine.category.isEmpty ? 'بدون تصنيف' : medicine.category}',
                                    style: TextStyle(color: palette.muted, fontSize: 12),
                                  ),
                                ],
                              ),
                            ),
                            const SizedBox(width: 8),
                            Column(
                              crossAxisAlignment: CrossAxisAlignment.end,
                              children: [
                                Text(
                                  '${medicine.price.toStringAsFixed(2)} ج.م',
                                  style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700),
                                ),
                                Text(
                                  'كود ${medicine.code}',
                                  style: TextStyle(color: palette.muted, fontSize: 11),
                                ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 80),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
