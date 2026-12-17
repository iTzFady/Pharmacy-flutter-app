import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/models/requested_medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/requested_medicines_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class RequestedMedicinesScreen extends StatefulWidget {
  const RequestedMedicinesScreen({super.key});

  @override
  State<RequestedMedicinesScreen> createState() => _RequestedMedicinesScreenState();
}

class _RequestedMedicinesScreenState extends State<RequestedMedicinesScreen> {
  late final RequestedMedicinesViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = RequestedMedicinesViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _showAddDialog() async {
    final nameController = TextEditingController();
    final patientController = TextEditingController();
    final quantityController = TextEditingController();
    final formKey = GlobalKey<FormState>();
    bool saving = false;

    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: context.palette.card,
      shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(24))),
      builder: (context) {
        final palette = context.palette;
        return StatefulBuilder(
          builder: (context, setModalState) {
            Future<void> submit() async {
              if (!formKey.currentState!.validate()) return;
              setModalState(() => saving = true);
              try {
                await _vm.add(
                  medicineName: nameController.text.trim(),
                  patientName: patientController.text.trim(),
                  quantity: int.parse(quantityController.text.trim()),
                );
                if (!context.mounted) return;
                Navigator.pop(context);
                if (mounted) _showSnack('تمت إضافة الطلب');
              } catch (_) {
                setModalState(() => saving = false);
                if (!context.mounted) return;
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تعذر حفظ الطلب. حاول مرة أخرى.')));
              }
            }

            return Padding(
              padding: EdgeInsets.only(left: 20, right: 20, top: 20, bottom: MediaQuery.of(context).viewInsets.bottom + 20),
              child: Form(
                key: formKey,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(color: palette.border, borderRadius: BorderRadius.circular(99)),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'طلب دواء جديد',
                      style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: palette.text),
                    ),
                    const SizedBox(height: 16),
                    TextFormField(
                      controller: nameController,
                      decoration: const InputDecoration(labelText: 'اسم الدواء *', prefixIcon: Icon(Icons.medication_outlined)),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'اسم الدواء مطلوب' : null,
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: quantityController,
                      keyboardType: TextInputType.number,
                      inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                      decoration: const InputDecoration(labelText: 'الكمية المطلوبة *', prefixIcon: Icon(Icons.numbers_rounded)),
                      validator: (v) {
                        final n = int.tryParse((v ?? '').trim());
                        if (n == null || n <= 0) return 'أدخل كمية صحيحة';
                        return null;
                      },
                    ),
                    const SizedBox(height: 12),
                    TextFormField(
                      controller: patientController,
                      decoration: const InputDecoration(labelText: 'اسم المريض *', prefixIcon: Icon(Icons.person_outline_rounded)),
                      validator: (v) => (v ?? '').trim().isEmpty ? 'اسم المريض مطلوب' : null,
                    ),
                    const SizedBox(height: 18),
                    ElevatedButton(
                      onPressed: saving ? null : submit,
                      child: saving
                          ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                          : const Text('حفظ الطلب'),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    nameController.dispose();
    patientController.dispose();
    quantityController.dispose();
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  Future<void> _delete(RequestedMedicine item) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الطلب'),
        content: Text('هل تريد حذف طلب "${item.medicineName}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(
            style: FilledButton.styleFrom(backgroundColor: AppColors.danger),
            onPressed: () => Navigator.pop(context, true),
            child: const Text('حذف'),
          ),
        ],
      ),
    );
    if (confirm != true) return;
    await _vm.delete(item.id);
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('العلاج المطلوب')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                if (!_vm.isReady) return const Center(child: CircularProgressIndicator());
                if (_vm.streamError != null) return const Center(child: Text('تعذر تحميل الطلبات.'));
                final pending = _vm.pending;
                final done = _vm.done;
                return ListView(
                  padding: const EdgeInsets.all(20),
                  children: [
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: palette.card.withValues(alpha: 0.96),
                        borderRadius: BorderRadius.circular(18),
                        border: Border.all(color: palette.border),
                      ),
                      child: Row(
                        children: [
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  'طلبات الأدوية',
                                  style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                                ),
                                const SizedBox(height: 4),
                                Text(
                                  'سجّل الأدوية الناقصة أو المطلوبة للمرضى وتابع حالتها.',
                                  style: TextStyle(color: palette.muted, height: 1.4),
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 12),
                          CircleAvatar(
                            backgroundColor: palette.primarySoft,
                            foregroundColor: AppColors.primary,
                            child: Text('${pending.length}'),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    if (_vm.items.isEmpty)
                      const EmptyState(
                        icon: Icons.playlist_add_check_rounded,
                        title: 'لا توجد طلبات',
                        message: 'أضف طلبًا عندما يحتاج مريض إلى دواء غير متوفر أو مطلوب.',
                      )
                    else ...[
                      if (pending.isNotEmpty) ...[
                        const _SectionTitle(title: 'قيد الانتظار'),
                        const SizedBox(height: 8),
                        ...pending.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RequestCard(
                              item: item,
                              onToggle: () => _vm.toggleFulfilled(item),
                              onDelete: () => _delete(item),
                            ),
                          ),
                        ),
                      ],
                      if (done.isNotEmpty) ...[
                        const SizedBox(height: 8),
                        const _SectionTitle(title: 'تم التنفيذ'),
                        const SizedBox(height: 8),
                        ...done.map(
                          (item) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _RequestCard(
                              item: item,
                              onToggle: () => _vm.toggleFulfilled(item),
                              onDelete: () => _delete(item),
                            ),
                          ),
                        ),
                      ],
                    ],
                    const SizedBox(height: 80),
                  ],
                );
              },
            ),
          ),
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: _showAddDialog,
        icon: const Icon(Icons.add),
        label: const Text('طلب جديد'),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  const _SectionTitle({required this.title});
  final String title;
  @override
  Widget build(BuildContext context) => Text(
        title,
        style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: context.palette.text),
      );
}

class _RequestCard extends StatelessWidget {
  const _RequestCard({required this.item, required this.onToggle, required this.onDelete});
  final RequestedMedicine item;
  final VoidCallback onToggle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Checkbox(value: item.fulfilled, onChanged: (_) => onToggle(), activeColor: AppColors.primary),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  item.medicineName,
                  style: TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                    color: palette.text,
                    decoration: item.fulfilled ? TextDecoration.lineThrough : null,
                  ),
                ),
                const SizedBox(height: 2),
                Text(
                  'المريض: ${item.patientName} • الكمية: ${item.quantity}',
                  style: TextStyle(color: palette.muted, fontSize: 13),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onDelete,
            icon: const Icon(Icons.delete_outline_rounded),
            color: AppColors.danger,
            tooltip: 'حذف',
          ),
        ],
      ),
    );
  }
}
