import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/services/export_service.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/inventory_view_model.dart';
import 'package:pharmacy/viewmodels/sold_history_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';

class BackupScreen extends StatefulWidget {
  const BackupScreen({super.key});

  @override
  State<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends State<BackupScreen> {
  final _importController = TextEditingController();
  final _inventoryVm = InventoryViewModel(PharmacyService.instance);
  final _soldVm = SoldHistoryViewModel(PharmacyService.instance);
  bool _importing = false;

  @override
  void initState() {
    super.initState();
    _inventoryVm.start();
    _soldVm.start();
  }

  @override
  void dispose() {
    _importController.dispose();
    _inventoryVm.dispose();
    _soldVm.dispose();
    super.dispose();
  }

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _pasteFromClipboard() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text ?? '';
    if (!mounted) return;
    _importController.text = text;
    if (text.trim().isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('الحافظة فارغة.')));
    }
  }

  Future<void> _importBackup() async {
    if (_importing) return;
    final raw = _importController.text.trim();
    if (raw.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(const SnackBar(content: Text('الصق محتوى نسخة JSON أولًا.')));
      return;
    }
    setState(() => _importing = true);
    try {
      final medicines = ExportService.parseBackupMedicines(raw);
      final count = await PharmacyService.instance.importMedicines(
        medicines,
        source: 'استيراد نسخة احتياطية JSON',
      );
      if (!mounted) return;
      setState(() => _importing = false);
      _importController.clear();
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(count == 0 ? 'كل الأدوية الموجودة في النسخة موجودة بالفعل.' : 'تم استيراد $count دواء جديد.'),
          ),
        );
    } catch (e) {
      if (!mounted) return;
      setState(() => _importing = false);
      final message = e is FormatException
          ? e.message
          : e is StateError
              ? e.message
              : 'تعذر قراءة النسخة الاحتياطية. تأكد من صحة ملف JSON.';
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(message)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('النسخ الاحتياطي والتصدير')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 900),
            child: ListenableBuilder(
              listenable: Listenable.merge([_inventoryVm, _soldVm]),
              builder: (context, _) {
                final ready = _inventoryVm.isReady && _soldVm.isReady;
                return ListView(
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
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'تصدير البيانات',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'انسخ نسخة JSON للاحتفاظ بالمخزون وسجل الصرف، أو صدّر CSV لفتحه في Excel.',
                            style: TextStyle(color: palette.muted, height: 1.4),
                          ),
                          const SizedBox(height: 14),
                          if (!ready)
                            const Center(child: Padding(padding: EdgeInsets.all(12), child: CircularProgressIndicator()))
                          else ...[
                            ElevatedButton.icon(
                              onPressed: () => _copy(
                                ExportService.backupJson(
                                  medicines: _inventoryVm.medicines,
                                  sold: _soldVm.items,
                                ),
                                'تم نسخ النسخة الاحتياطية JSON',
                              ),
                              icon: const Icon(Icons.backup_outlined),
                              label: const Text('نسخ نسخة احتياطية JSON'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => _copy(
                                ExportService.medicinesCsv(_inventoryVm.medicines),
                                'تم نسخ المخزون CSV',
                              ),
                              icon: const Icon(Icons.inventory_2_outlined),
                              label: const Text('نسخ المخزون CSV'),
                            ),
                            const SizedBox(height: 10),
                            OutlinedButton.icon(
                              onPressed: () => _copy(
                                ExportService.soldCsv(_soldVm.items),
                                'تم نسخ سجل الصرف CSV',
                              ),
                              icon: const Icon(Icons.table_chart_outlined),
                              label: const Text('نسخ سجل الصرف CSV'),
                            ),
                          ],
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    Container(
                      padding: const EdgeInsets.all(18),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(20),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Text(
                            'استيراد نسخة احتياطية (أدوية فقط)',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'ألصق محتوى JSON هنا. سيتم إضافة الأدوية غير الموجودة فقط دون حذف أو تعديل الموجود.',
                            style: TextStyle(color: palette.muted, height: 1.4),
                          ),
                          const SizedBox(height: 12),
                          TextField(
                            controller: _importController,
                            maxLines: 6,
                            decoration: const InputDecoration(
                              hintText: '{"medicines": [...]}',
                              alignLabelWithHint: true,
                            ),
                          ),
                          const SizedBox(height: 10),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: _pasteFromClipboard,
                                icon: const Icon(Icons.content_paste_rounded),
                                label: const Text('لصق من الحافظة'),
                              ),
                              ElevatedButton.icon(
                                onPressed: _importing ? null : _importBackup,
                                icon: _importing
                                    ? const SizedBox(
                                        width: 18,
                                        height: 18,
                                        child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                                      )
                                    : const Icon(Icons.restore_rounded),
                                label: Text(_importing ? 'جارٍ الاستيراد...' : 'استيراد الأدوية'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 80),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
