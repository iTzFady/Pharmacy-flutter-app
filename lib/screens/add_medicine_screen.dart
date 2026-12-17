import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/add_medicine_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';

class AddMedicineScreen extends StatefulWidget {
  const AddMedicineScreen({super.key, this.medicine});

  final Medicine? medicine;

  bool get isEditing => medicine != null;

  @override
  State<AddMedicineScreen> createState() => _AddMedicineScreenState();
}

class _AddMedicineScreenState extends State<AddMedicineScreen> {
  final _formKey = GlobalKey<FormState>();
  late final AddMedicineViewModel _vm;

  late final TextEditingController _codeController;
  late final TextEditingController _nameController;
  late final TextEditingController _apiController;
  late final TextEditingController _expiryController;
  late final TextEditingController _entryDateController;
  late final TextEditingController _quantityController;
  late final TextEditingController _soldController;

  @override
  void initState() {
    super.initState();
    _vm = AddMedicineViewModel(PharmacyService.instance, original: widget.medicine);
    final m = widget.medicine;
    _codeController = TextEditingController(text: m != null && m.code != 0 ? m.code.toString() : '');
    _nameController = TextEditingController(text: m?.name ?? '');
    _apiController = TextEditingController(text: m?.api ?? '');
    _expiryController = TextEditingController(text: m?.expiryDate ?? '');
    _entryDateController = TextEditingController(
      text: m?.entryDate ?? DateFormat('dd/MM/yyyy').format(DateTime.now()),
    );
    _quantityController = TextEditingController(text: m != null ? m.quantity.toString() : '');
    _soldController = TextEditingController(text: m != null ? m.sold.toString() : '0');
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _apiController.dispose();
    _expiryController.dispose();
    _entryDateController.dispose();
    _quantityController.dispose();
    _soldController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _pickDate(TextEditingController controller) async {
    final initial = _parseDate(controller.text) ?? DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: initial,
      firstDate: DateTime(2000),
      lastDate: DateTime(2100),
      locale: const Locale('ar'),
      helpText: 'اختر التاريخ',
    );
    if (picked == null) return;
    controller.text = DateFormat('dd/MM/yyyy').format(picked);
    setState(() {});
  }

  DateTime? _parseDate(String value) {
    final trimmed = value.trim();
    if (trimmed.isEmpty) return null;
    final normalized = trimmed.replaceAll('-', '/');
    final parts = normalized.split('/');
    if (parts.length != 3) return null;
    final d = int.tryParse(parts[0]);
    final m = int.tryParse(parts[1]);
    final y = int.tryParse(parts[2]);
    if (d == null || m == null || y == null) return null;
    return DateTime(y, m, d);
  }

  Future<void> _save() async {
    final form = _formKey.currentState;
    if (form == null || !form.validate()) return;

    final quantity = int.parse(_quantityController.text.trim());
    final sold = int.parse(_soldController.text.trim());
    if (sold > quantity) {
      _showSnack('الكمية المصروفة لا يمكن أن تكون أكبر من إجمالي الكمية.');
      return;
    }

    final medicine = Medicine(
      id: widget.medicine?.id ?? '',
      code: int.tryParse(_codeController.text.trim()) ?? 0,
      name: _nameController.text.trim(),
      api: _apiController.text.trim(),
      expiryDate: _expiryController.text.trim(),
      entryDate: _entryDateController.text.trim(),
      quantity: quantity,
      sold: sold,
    );

    final error = await _vm.save(medicine);
    if (!mounted) return;
    if (error != null) {
      _showSnack(error);
      return;
    }
    Navigator.pop(context);
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(widget.isEditing ? 'تم تحديث الدواء' : 'تمت إضافة الدواء')),
    );
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'تعديل الدواء' : 'إضافة دواء جديد'),
      ),
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 700),
              child: Container(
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
                      const Text(
                        'بيانات الدواء',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: AppColors.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      const Text(
                        'أدخل البيانات بدقة لتسهيل البحث والصرف ومتابعة الصلاحية.',
                        style: TextStyle(color: AppColors.textMuted, height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      TextFormField(
                        controller: _nameController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'اسم الدواء *',
                          hintText: 'مثال: Panadol Extra',
                          prefixIcon: Icon(Icons.medication_outlined),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return 'اسم الدواء مطلوب';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      TextFormField(
                        controller: _apiController,
                        textInputAction: TextInputAction.next,
                        decoration: const InputDecoration(
                          labelText: 'المادة الفعالة *',
                          hintText: 'مثال: Paracetamol',
                          prefixIcon: Icon(Icons.science_outlined),
                        ),
                        validator: (value) {
                          if ((value ?? '').trim().isEmpty) return 'المادة الفعالة مطلوبة';
                          return null;
                        },
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 520;
                          final codeField = TextFormField(
                            controller: _codeController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: 'الكود',
                              hintText: '101',
                              prefixIcon: Icon(Icons.qr_code_2_outlined),
                            ),
                          );
                          final quantityField = TextFormField(
                            controller: _quantityController,
                            keyboardType: TextInputType.number,
                            textInputAction: TextInputAction.next,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: 'الكمية *',
                              hintText: '50',
                              prefixIcon: Icon(Icons.inventory_2_outlined),
                            ),
                            validator: (value) {
                              final n = int.tryParse((value ?? '').trim());
                              if (n == null) return 'أدخل كمية صحيحة';
                              if (n < 0) return 'الكمية غير صحيحة';
                              return null;
                            },
                          );
                          if (narrow) {
                            return Column(children: [codeField, const SizedBox(height: 14), quantityField]);
                          }
                          return Row(children: [Expanded(child: codeField), const SizedBox(width: 12), Expanded(child: quantityField)]);
                        },
                      ),
                      const SizedBox(height: 14),
                      LayoutBuilder(
                        builder: (context, constraints) {
                          final narrow = constraints.maxWidth < 520;
                          final entryField = TextFormField(
                            controller: _entryDateController,
                            readOnly: true,
                            onTap: () => _pickDate(_entryDateController),
                            decoration: const InputDecoration(
                              labelText: 'تاريخ الإضافة *',
                              prefixIcon: Icon(Icons.calendar_today_outlined),
                              suffixIcon: Icon(Icons.arrow_drop_down),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) return 'اختر التاريخ';
                              return null;
                            },
                          );
                          final expiryField = TextFormField(
                            controller: _expiryController,
                            readOnly: true,
                            onTap: () => _pickDate(_expiryController),
                            decoration: const InputDecoration(
                              labelText: 'تاريخ الصلاحية *',
                              prefixIcon: Icon(Icons.event_busy_outlined),
                              suffixIcon: Icon(Icons.arrow_drop_down),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) return 'اختر تاريخ الصلاحية';
                              return null;
                            },
                          );
                          if (narrow) {
                            return Column(children: [entryField, const SizedBox(height: 14), expiryField]);
                          }
                          return Row(children: [Expanded(child: entryField), const SizedBox(width: 12), Expanded(child: expiryField)]);
                        },
                      ),
                      if (widget.isEditing) ...[
                        const SizedBox(height: 14),
                        TextFormField(
                          controller: _soldController,
                          keyboardType: TextInputType.number,
                          inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                          decoration: const InputDecoration(
                            labelText: 'الكمية المصروفة',
                            prefixIcon: Icon(Icons.outbox_outlined),
                          ),
                          validator: (value) {
                            final n = int.tryParse((value ?? '').trim());
                            if (n == null) return 'أدخل رقمًا صحيحًا';
                            if (n < 0) return 'غير صحيح';
                            return null;
                          },
                        ),
                      ],
                      const SizedBox(height: 24),
                      ListenableBuilder(
                        listenable: _vm,
                        builder: (context, _) {
                          return ElevatedButton(
                            onPressed: _vm.isLoading ? null : _save,
                            child: _vm.isLoading
                                ? const SizedBox(
                                    width: 22,
                                    height: 22,
                                    child: CircularProgressIndicator(strokeWidth: 2.2, color: Colors.white),
                                  )
                                : Text(widget.isEditing ? 'حفظ التعديلات' : 'إضافة الدواء'),
                          );
                        },
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
