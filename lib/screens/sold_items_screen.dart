import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/models/sold_medicine.dart';
import 'package:pharmacy/services/export_service.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/sold_history_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class SoldItemsScreen extends StatefulWidget {
  const SoldItemsScreen({super.key});

  @override
  State<SoldItemsScreen> createState() => _SoldItemsScreenState();
}

class _SoldItemsScreenState extends State<SoldItemsScreen> {
  final _searchController = TextEditingController();
  late final SoldHistoryViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = SoldHistoryViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _copyReceipt(SoldMedicine item) async {
    await Clipboard.setData(ClipboardData(text: ExportService.receiptText(item: item)));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('تم نسخ الفاتورة')));
  }

  Future<void> _returnItem(SoldMedicine item) async {
    final reasonController = TextEditingController();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        title: const Text('تسجيل مرتجع'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('إرجاع ${item.quantity} من "${item.medicineName}" إلى المخزون؟'),
            const SizedBox(height: 12),
            TextField(
              controller: reasonController,
              decoration: const InputDecoration(
                labelText: 'سبب الإرجاع (اختياري)',
                prefixIcon: Icon(Icons.notes_rounded),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(dialogContext, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(dialogContext, true), child: const Text('تأكيد الإرجاع')),
        ],
      ),
    );
    if (confirmed != true) {
      reasonController.dispose();
      return;
    }
    final error = await _vm.returnItem(item, reason: reasonController.text.trim());
    reasonController.dispose();
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(error ?? 'تم تسجيل المرتجع وإعادة الكمية للمخزون')));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('سجل الصرف')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final items = _vm.filteredItems;
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    TextField(
                      controller: _searchController,
                      onChanged: _vm.setQuery,
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم المريض أو الدواء أو الكود',
                        prefixIcon: const Icon(Icons.search_rounded),
                        suffixIcon: _vm.query.trim().isEmpty
                            ? null
                            : IconButton(
                                onPressed: () {
                                  _searchController.clear();
                                  _vm.clearQuery();
                                },
                                icon: const Icon(Icons.close_rounded),
                              ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (!_vm.isReady)
                      const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                    else if (_vm.streamError != null)
                      const _ErrorBox(message: 'تعذر تحميل سجل الصرف.')
                    else if (_vm.items.isEmpty)
                      const EmptyState(icon: Icons.outbox_outlined, title: 'لا يوجد صرف بعد', message: 'عند صرف أي دواء لمريض سيظهر السجل هنا.')
                    else if (items.isEmpty)
                      const EmptyState(icon: Icons.search_off_rounded, title: 'لا توجد نتائج', message: 'جرّب اسم مريض أو دواء مختلف.')
                    else
                      ...List.generate(
                        items.length,
                        (index) => Padding(
                          padding: const EdgeInsets.only(bottom: 12),
                          child: _SoldCard(
                            item: items[index],
                            onReturn: items[index].returned ? null : () => _returnItem(items[index]),
                            onCopyReceipt: () => _copyReceipt(items[index]),
                          ),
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

class _SoldCard extends StatelessWidget {
  const _SoldCard({
    required this.item,
    required this.onCopyReceipt,
    this.onReturn,
  });
  final SoldMedicine item;
  final VoidCallback? onReturn;
  final VoidCallback onCopyReceipt;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  item.medicineName.isEmpty ? 'دواء' : item.medicineName,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.text),
                ),
              ),
              if (item.returned)
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: palette.dangerSoft, borderRadius: BorderRadius.circular(999)),
                  child: const Text('مرتجع', style: TextStyle(color: AppColors.danger, fontWeight: FontWeight.w700, fontSize: 12)),
                )
              else
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: palette.primarySoft, borderRadius: BorderRadius.circular(999)),
                  child: Text(
                    'الكمية: ${item.quantity}',
                    style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w700, fontSize: 12),
                  ),
                ),
            ],
          ),
          if (item.api.isNotEmpty) ...[
            const SizedBox(height: 2),
            Text(item.api, style: TextStyle(color: palette.muted, fontSize: 13)),
          ],
          const SizedBox(height: 12),
          Wrap(
            spacing: 16,
            runSpacing: 8,
            children: [
              _Meta(icon: Icons.person_outline_rounded, text: item.patientName.isEmpty ? 'غير محدد' : item.patientName),
              _Meta(icon: Icons.calendar_today_outlined, text: item.date.isEmpty ? '-' : item.date),
              if (item.code != 0) _Meta(icon: Icons.qr_code_2_outlined, text: item.code.toString()),
              if (item.effectiveTotalPrice > 0)
                _Meta(
                  icon: Icons.payments_outlined,
                  text: '${item.effectiveTotalPrice.toStringAsFixed(2)} ج.م',
                ),
              if (item.returned && item.returnedAt.isNotEmpty)
                _Meta(icon: Icons.assignment_return_outlined, text: 'أُرجع في ${item.returnedAt}'),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.end,
            children: [
              TextButton.icon(
                onPressed: onCopyReceipt,
                icon: const Icon(Icons.copy_rounded, size: 18),
                label: const Text('نسخ الفاتورة'),
              ),
              if (onReturn != null)
                TextButton.icon(
                  onPressed: onReturn,
                  icon: const Icon(Icons.assignment_return_outlined, size: 18),
                  label: const Text('مرتجع'),
                  style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: palette.muted),
        const SizedBox(width: 4),
        Text(text, style: TextStyle(color: palette.text, fontSize: 13, fontWeight: FontWeight.w600)),
      ],
    );
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: context.palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: context.palette.border),
      ),
      child: Text(message, textAlign: TextAlign.center),
    );
  }
}
