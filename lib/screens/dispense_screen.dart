import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/dispense_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';

class DispenseScreen extends StatefulWidget {
  const DispenseScreen({super.key, required this.medicine});

  final Medicine medicine;

  @override
  State<DispenseScreen> createState() => _DispenseScreenState();
}

class _DispenseScreenState extends State<DispenseScreen> {
  final _formKey = GlobalKey<FormState>();
  final _patientController = TextEditingController();
  final _quantityController = TextEditingController(text: '1');
  late final DispenseViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = DispenseViewModel(PharmacyService.instance, widget.medicine);
  }

  @override
  void dispose() {
    _patientController.dispose();
    _quantityController.dispose();
    _vm.dispose();
    super.dispose();
  }

  void _syncQuantity(String value) {
    final parsed = int.tryParse(value.trim());
    if (parsed != null) _vm.setQuantity(parsed);
  }

  void _changeQuantity(int delta) {
    _vm.setQuantity(_vm.quantity + delta);
    _quantityController.text = _vm.quantity.toString();
    _quantityController.selection = TextSelection.fromPosition(TextPosition(offset: _quantityController.text.length));
  }

  Future<void> _submit() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تأكيد الصرف'),
        content: Text('صرف ${_vm.quantity} من "${widget.medicine.name}" للمريض "${_patientController.text.trim()}"؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('تأكيد')),
        ],
      ),
    );
    if (confirm != true) return;

    final error = await _vm.submit(patientName: _patientController.text);
    if (!mounted) return;
    if (error != null) {
      ScaffoldMessenger.of(context)..hideCurrentSnackBar()..showSnackBar(SnackBar(content: Text(error)));
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('تم صرف الدواء بنجاح')));
  }

  @override
  Widget build(BuildContext context) {
    final medicine = widget.medicine;
    final remaining = medicine.remaining;

    return Scaffold(
      appBar: AppBar(title: const Text('صرف دواء')),
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: ListenableBuilder(
                listenable: _vm,
                builder: (context, _) {
                  final remainingAfter = (remaining - _vm.quantity).clamp(0, 999999);
                  return Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      _MedicineSummary(medicine: medicine),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(20),
                        decoration: BoxDecoration(
                          color: Colors.white.withValues(alpha: 0.94),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(color: AppColors.border),
                        ),
                        child: Form(
                          key: _formKey,
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              const Text('بيانات الصرف', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: AppColors.text)),
                              const SizedBox(height: 16),
                              TextFormField(
                                controller: _patientController,
                                textInputAction: TextInputAction.next,
                                decoration: const InputDecoration(labelText: 'اسم المريض *', hintText: 'اكتب اسم المريض', prefixIcon: Icon(Icons.person_outline_rounded)),
                                validator: (value) => (value ?? '').trim().isEmpty ? 'اسم المريض مطلوب' : null,
                              ),
                              const SizedBox(height: 14),
                              TextFormField(
                                controller: _quantityController,
                                keyboardType: TextInputType.number,
                                inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                                onChanged: _syncQuantity,
                                decoration: InputDecoration(
                                  labelText: 'الكمية المصروفة *',
                                  prefixIcon: const Icon(Icons.numbers_rounded),
                                  suffixIcon: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      IconButton(onPressed: () => _changeQuantity(-1), icon: const Icon(Icons.remove_circle_outline), tooltip: 'تقليل'),
                                      IconButton(onPressed: () => _changeQuantity(1), icon: const Icon(Icons.add_circle_outline), tooltip: 'زيادة'),
                                    ],
                                  ),
                                ),
                                validator: (value) {
                                  final n = int.tryParse((value ?? '').trim());
                                  if (n == null || n <= 0) return 'أدخل كمية صحيحة';
                                  if (n > remaining) return 'المتاح $remaining فقط';
                                  return null;
                                },
                              ),
                              const SizedBox(height: 8),
                              Text('المتبقي بعد الصرف: $remainingAfter', style: const TextStyle(color: AppColors.textMuted, fontSize: 13)),
                              const SizedBox(height: 20),
                              ElevatedButton(
                                onPressed: _vm.isLoading || remaining <= 0 ? null : _submit,
                                child: _vm.isLoading
                                    ? const SizedBox(width: 22, height: 22, child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white))
                                    : const Text('تأكيد الصرف'),
                              ),
                              if (remaining <= 0) ...[
                                const SizedBox(height: 10),
                                const Text('هذا الدواء غير متاح حاليًا في المخزون.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.danger)),
                              ],
                            ],
                          ),
                        ),
                      ),
                    ],
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _MedicineSummary extends StatelessWidget {
  const _MedicineSummary({required this.medicine});
  final Medicine medicine;

  @override
  Widget build(BuildContext context) {
    final remaining = medicine.remaining;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(24), border: Border.all(color: AppColors.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(width: 48, height: 48, decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(14)), child: const Icon(Icons.medication_outlined, color: AppColors.primary)),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(medicine.name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.2)),
                    const SizedBox(height: 2),
                    Text(medicine.api.isEmpty ? 'بدون مادة فعالة' : medicine.api, style: const TextStyle(color: AppColors.textMuted)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          const Divider(),
          const SizedBox(height: 12),
          Wrap(
            spacing: 10,
            runSpacing: 10,
            children: [
              _InfoBox(label: 'الكود', value: medicine.code == 0 ? '-' : medicine.code.toString()),
              _InfoBox(label: 'الصلاحية', value: medicine.expiryDate.isEmpty ? '-' : medicine.expiryDate),
              _InfoBox(label: 'إجمالي الكمية', value: medicine.quantity.toString()),
              _InfoBox(label: 'تم صرفه', value: medicine.sold.toString()),
              _InfoBox(label: 'المتاح الآن', value: remaining.toString(), highlight: true),
            ],
          ),
        ],
      ),
    );
  }
}

class _InfoBox extends StatelessWidget {
  const _InfoBox({required this.label, required this.value, this.highlight = false});
  final String label;
  final String value;
  final bool highlight;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 150,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: highlight ? AppColors.primarySoft : AppColors.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: highlight ? AppColors.primary.withValues(alpha: 0.2) : AppColors.border),
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textMuted)),
        const SizedBox(height: 4),
        Text(value, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w800, color: highlight ? AppColors.primaryDark : AppColors.text)),
      ]),
    );
  }
}
