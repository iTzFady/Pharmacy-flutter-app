import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/inventory_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class StockAdjustmentScreen extends StatefulWidget {
  const StockAdjustmentScreen({super.key});

  @override
  State<StockAdjustmentScreen> createState() => _StockAdjustmentScreenState();
}

class _StockAdjustmentScreenState extends State<StockAdjustmentScreen> {
  final _searchController = TextEditingController();
  late final InventoryViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = InventoryViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _openAdjustDialog(Medicine medicine, {required bool isAdd}) async {
    final qtyController = TextEditingController();
    final reasonController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    var saving = false;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: Text(isAdd ? 'إضافة كمية للمخزون' : 'خصم كمية من المخزون'),
              content: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Align(
                      alignment: AlignmentDirectional.centerStart,
                      child: Text(
                        '${medicine.name} • المتبقي ${medicine.remaining}',
                        style: TextStyle(color: context.palette.muted, fontSize: 12),
                      ),
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: qtyController,
                      autofocus: true,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: InputDecoration(
                        labelText: isAdd ? 'الكمية المضافة *' : 'الكمية المخصومة *',
                        prefixIcon: const Icon(Icons.numbers_rounded),
                      ),
                      validator: (value) {
                        final n = int.tryParse((value ?? '').trim());
                        if (n == null || n <= 0) return 'أدخل كمية صحيحة أكبر من صفر';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: reasonController,
                      decoration: InputDecoration(
                        labelText: 'السبب *',
                        hintText: isAdd ? 'مثال: فاتورة شراء جديدة' : 'مثال: تلف أو انتهاء صلاحية',
                        prefixIcon: const Icon(Icons.notes_rounded),
                      ),
                      validator: (value) {
                        if ((value ?? '').trim().isEmpty) return 'سبب التسوية مطلوب';
                        return null;
                      },
                    ),
                  ],
                ),
              ),
              actions: [
                TextButton(
                  onPressed: saving ? null : () => Navigator.pop(dialogContext, false),
                  child: const Text('إلغاء'),
                ),
                FilledButton(
                  onPressed: saving
                      ? null
                      : () async {
                          if (!(formKey.currentState?.validate() ?? false)) return;
                          setDialogState(() => saving = true);
                          final qty = int.parse(qtyController.text.trim());
                          try {
                            await _vm.adjustStock(
                              medicine: medicine,
                              delta: isAdd ? qty : -qty,
                              reason: reasonController.text.trim(),
                            );
                            if (dialogContext.mounted) Navigator.pop(dialogContext, true);
                          } catch (e) {
                            if (dialogContext.mounted) {
                              setDialogState(() => saving = false);
                              final message = e is StateError
                                  ? e.message
                                  : e is ArgumentError
                                      ? (e.message?.toString() ?? 'بيانات غير صالحة.')
                                      : 'تعذر تنفيذ التسوية. حاول مرة أخرى.';
                              ScaffoldMessenger.of(dialogContext)
                                ..hideCurrentSnackBar()
                                ..showSnackBar(SnackBar(content: Text(message)));
                            }
                          }
                        },
                  child: saving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                        )
                      : Text(isAdd ? 'إضافة' : 'خصم'),
                ),
              ],
            );
          },
        );
      },
    );

    if (confirmed == true && mounted) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(isAdd ? 'تمت إضافة الكمية للمخزون' : 'تم خصم الكمية من المخزون')));
    }
    qtyController.dispose();
    reasonController.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('تسوية المخزون')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final items = _vm.filteredMedicines;
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.card,
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سجل تسويات المخزون',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'أضف الكميات الواردة أو اخصم التالف والمنتهي الصلاحية مع تسجيل السبب في سجل النشاط.',
                            style: TextStyle(color: palette.muted, height: 1.4),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextField(
                      controller: _searchController,
                      onChanged: _vm.setQuery,
                      decoration: InputDecoration(
                        hintText: 'ابحث باسم الدواء أو الكود أو الباركود',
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
                      const Padding(
                        padding: EdgeInsets.only(top: 48),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (_vm.streamError != null)
                      const Center(child: Text('تعذر تحميل المخزون.'))
                    else if (_vm.medicines.isEmpty)
                      const EmptyState(
                        icon: Icons.inventory_2_outlined,
                        title: 'المخزون فارغ',
                        message: 'أضف أدوية أولًا ثم يمكنك تسوية الكميات من هنا.',
                      )
                    else if (items.isEmpty)
                      const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'لا توجد نتائج',
                        message: 'جرّب اسم دواء آخر أو ابحث بالكود.',
                      )
                    else
                      ...items.map(
                        (medicine) => Padding(
                          padding: const EdgeInsets.only(bottom: 10),
                          child: _AdjustCard(
                            medicine: medicine,
                            onAdd: () => _openAdjustDialog(medicine, isAdd: true),
                            onRemove: () => _openAdjustDialog(medicine, isAdd: false),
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

class _AdjustCard extends StatelessWidget {
  const _AdjustCard({
    required this.medicine,
    required this.onAdd,
    required this.onRemove,
  });

  final Medicine medicine;
  final VoidCallback onAdd;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: const Icon(Icons.medication_outlined, color: AppColors.primary),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  medicine.name.isEmpty ? 'دواء' : medicine.name,
                  style: TextStyle(fontWeight: FontWeight.w800, color: palette.text),
                ),
                const SizedBox(height: 2),
                Text(
                  'المتبقي: ${medicine.remaining} • الإجمالي: ${medicine.quantity} • المصروف: ${medicine.sold}',
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
                if (medicine.batches.isNotEmpty)
                  Text(
                    'عدد الدفعات: ${medicine.batches.length}',
                    style: TextStyle(color: palette.muted, fontSize: 12),
                  ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onRemove,
            tooltip: 'خصم كمية',
            icon: const Icon(Icons.remove_rounded),
            style: IconButton.styleFrom(
              backgroundColor: palette.dangerSoft,
              foregroundColor: AppColors.danger,
            ),
          ),
          const SizedBox(width: 4),
          IconButton.filledTonal(
            onPressed: onAdd,
            tooltip: 'إضافة كمية',
            icon: const Icon(Icons.add_rounded),
            style: IconButton.styleFrom(
              backgroundColor: palette.successSoft,
              foregroundColor: AppColors.success,
            ),
          ),
        ],
      ),
    );
  }
}
