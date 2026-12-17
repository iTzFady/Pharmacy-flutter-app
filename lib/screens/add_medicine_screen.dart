import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pharmacy/constants/app_constants.dart';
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
  final FocusNode _nameFocusNode = FocusNode();
  late final TextEditingController _apiController;
  late final TextEditingController _expiryController;
  late final TextEditingController _entryDateController;
  late final TextEditingController _quantityController;
  late final TextEditingController _soldController;
  late final TextEditingController _priceController;
  late final TextEditingController _costController;
  late final TextEditingController _categoryController;
  late final TextEditingController _barcodeController;
  late final TextEditingController _thresholdController;
  late List<MedicineBatch> _batches;
  List<Medicine> _catalogSuggestions = const [];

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
    _priceController = TextEditingController(text: m != null && m.price != 0 ? m.price.toString() : '');
    _costController = TextEditingController(text: m != null && m.cost != 0 ? m.cost.toString() : '');
    _categoryController = TextEditingController(text: m?.category ?? '');
    _barcodeController = TextEditingController(text: m?.barcode ?? '');
    _thresholdController = TextEditingController(text: (m?.lowStockThreshold ?? 5).toString());
    _batches = List<MedicineBatch>.of(m?.batches ?? const []);
    _loadCatalogSuggestions();
  }

  Future<void> _loadCatalogSuggestions() async {
    try {
      final raw = await rootBundle.loadString(AppConstants.egyptianCatalogAsset);
      final decoded = jsonDecode(raw);
      final list = decoded is Map ? decoded['medicines'] : decoded;
      if (list is! List) return;
      final items = <Medicine>[];
      for (final item in list) {
        if (item is! Map) continue;
        final medicine = Medicine.fromMap(Map<String, dynamic>.from(item));
        if (medicine.name.trim().isNotEmpty) items.add(medicine);
      }
      if (!mounted) return;
      setState(() => _catalogSuggestions = items);
    } catch (_) {
      // Autocomplete is optional; the form still works without the asset.
    }
  }

  void _applySuggestion(Medicine medicine) {
    _nameController.text = medicine.name;
    _apiController.text = medicine.api;
    if (medicine.code != 0) _codeController.text = medicine.code.toString();
    if (medicine.price > 0) _priceController.text = medicine.price.toString();
    if (medicine.cost > 0) _costController.text = medicine.cost.toString();
    if (medicine.category.isNotEmpty) _categoryController.text = medicine.category;
    if (medicine.barcode.isNotEmpty) _barcodeController.text = medicine.barcode;
    _thresholdController.text = medicine.lowStockThreshold.toString();
    FocusScope.of(context).unfocus();
    setState(() {});
  }

  @override
  void dispose() {
    _codeController.dispose();
    _nameController.dispose();
    _nameFocusNode.dispose();
    _apiController.dispose();
    _expiryController.dispose();
    _entryDateController.dispose();
    _quantityController.dispose();
    _soldController.dispose();
    _priceController.dispose();
    _costController.dispose();
    _categoryController.dispose();
    _barcodeController.dispose();
    _thresholdController.dispose();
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
    return Medicine.parseDate(value);
  }

  double _parseDouble(String value) => double.tryParse(value.trim().replaceAll(',', '.')) ?? 0;

  Future<void> _addBatch() async {
    final dialogFormKey = GlobalKey<FormState>();
    final expiryController = TextEditingController();
    final quantityController = TextEditingController();
    final costController = TextEditingController(text: _costController.text.trim());

    final batch = await showDialog<MedicineBatch>(
      context: context,
      builder: (dialogContext) {
        return StatefulBuilder(
          builder: (context, setDialogState) {
            return AlertDialog(
              title: const Text('إضافة دفعة مخزون'),
              content: Form(
                key: dialogFormKey,
                child: SingleChildScrollView(
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      TextFormField(
                        controller: expiryController,
                        readOnly: true,
                        onTap: () async {
                          final initial = _parseDate(expiryController.text) ?? DateTime.now();
                          final picked = await showDatePicker(
                            context: context,
                            initialDate: initial,
                            firstDate: DateTime(2000),
                            lastDate: DateTime(2100),
                            locale: const Locale('ar'),
                          );
                          if (picked == null) return;
                          setDialogState(() {
                            expiryController.text = DateFormat('dd/MM/yyyy').format(picked);
                          });
                        },
                        decoration: const InputDecoration(
                          labelText: 'تاريخ انتهاء الدفعة *',
                          prefixIcon: Icon(Icons.event_busy_outlined),
                        ),
                        validator: (value) => (value ?? '').trim().isEmpty ? 'اختر تاريخ الانتهاء' : null,
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: quantityController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                        decoration: const InputDecoration(
                          labelText: 'كمية الدفعة *',
                          prefixIcon: Icon(Icons.inventory_2_outlined),
                        ),
                        validator: (value) {
                          final n = int.tryParse((value ?? '').trim());
                          if (n == null || n <= 0) return 'أدخل كمية صحيحة';
                          return null;
                        },
                      ),
                      const SizedBox(height: 12),
                      TextFormField(
                        controller: costController,
                        keyboardType: const TextInputType.numberWithOptions(decimal: true),
                        decoration: const InputDecoration(
                          labelText: 'تكلفة الوحدة',
                          prefixIcon: Icon(Icons.payments_outlined),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              actions: [
                TextButton(onPressed: () => Navigator.pop(dialogContext), child: const Text('إلغاء')),
                FilledButton(
                  onPressed: () {
                    if (!(dialogFormKey.currentState?.validate() ?? false)) return;
                    Navigator.pop(
                      dialogContext,
                      MedicineBatch(
                        id: 'batch-${DateTime.now().microsecondsSinceEpoch}',
                        quantity: int.parse(quantityController.text.trim()),
                        expiryDate: expiryController.text.trim(),
                        cost: _parseDouble(costController.text),
                      ),
                    );
                  },
                  child: const Text('إضافة'),
                ),
              ],
            );
          },
        );
      },
    );

    expiryController.dispose();
    quantityController.dispose();
    costController.dispose();
    if (batch == null || !mounted) return;
    setState(() => _batches.add(batch));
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
      price: _parseDouble(_priceController.text),
      cost: _parseDouble(_costController.text),
      category: _categoryController.text.trim(),
      barcode: _barcodeController.text.trim(),
      lowStockThreshold: int.tryParse(_thresholdController.text.trim()) ?? 5,
      batches: List.unmodifiable(_batches),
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
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.isEditing ? 'تعديل الدواء' : 'إضافة دواء جديد'),
      ),
      body: AppBackground(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(20),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 720),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: palette.card.withValues(alpha: 0.96),
                  borderRadius: BorderRadius.circular(24),
                  border: Border.all(color: palette.border),
                ),
                child: Form(
                  key: _formKey,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Text(
                        'بيانات الدواء',
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w800,
                          color: palette.text,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        'أدخل البيانات بدقة لتسهيل البحث والصرف ومتابعة الصلاحية.',
                        style: TextStyle(color: palette.muted, height: 1.5),
                      ),
                      const SizedBox(height: 20),
                      RawAutocomplete<Medicine>(
                        textEditingController: _nameController,
                        focusNode: _nameFocusNode,
                        optionsBuilder: (value) {
                          final q = value.text.trim().toLowerCase();
                          if (q.isEmpty) return const Iterable<Medicine>.empty();
                          return _catalogSuggestions.where((m) {
                            return m.name.toLowerCase().contains(q) ||
                                m.api.toLowerCase().contains(q) ||
                                m.code.toString().contains(q);
                          }).take(8);
                        },
                        displayStringForOption: (m) => m.name,
                        onSelected: _applySuggestion,
                        fieldViewBuilder: (context, controller, focusNode, onFieldSubmitted) {
                          return TextFormField(
                            controller: controller,
                            focusNode: focusNode,
                            textInputAction: TextInputAction.next,
                            onFieldSubmitted: (_) => onFieldSubmitted(),
                            decoration: const InputDecoration(
                              labelText: 'اسم الدواء *',
                              hintText: 'مثال: Panadol Extra',
                              prefixIcon: Icon(Icons.medication_outlined),
                            ),
                            validator: (value) {
                              if ((value ?? '').trim().isEmpty) return 'اسم الدواء مطلوب';
                              return null;
                            },
                          );
                        },
                        optionsViewBuilder: (context, onSelected, options) {
                          final palette = context.palette;
                          return Align(
                            alignment: AlignmentDirectional.topStart,
                            child: Material(
                              color: palette.card,
                              elevation: 4,
                              borderRadius: BorderRadius.circular(14),
                              child: ConstrainedBox(
                                constraints: const BoxConstraints(maxHeight: 240, maxWidth: 620),
                                child: ListView.builder(
                                  padding: EdgeInsets.zero,
                                  shrinkWrap: true,
                                  itemCount: options.length,
                                  itemBuilder: (context, index) {
                                    final item = options.elementAt(index);
                                    return ListTile(
                                      dense: true,
                                      title: Text(item.name, style: TextStyle(color: palette.text, fontWeight: FontWeight.w700)),
                                      subtitle: Text(
                                        '${item.api}${item.price > 0 ? ' • ${item.price.toStringAsFixed(2)} ج.م' : ''}',
                                        style: TextStyle(color: palette.muted, fontSize: 12),
                                      ),
                                      onTap: () => onSelected(item),
                                    );
                                  },
                                ),
                              ),
                            ),
                          );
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
                          final categoryField = TextFormField(
                            controller: _categoryController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'التصنيف',
                              hintText: 'مثال: مسكنات',
                              prefixIcon: Icon(Icons.category_outlined),
                            ),
                          );
                          final barcodeField = TextFormField(
                            controller: _barcodeController,
                            textInputAction: TextInputAction.next,
                            decoration: const InputDecoration(
                              labelText: 'الباركود',
                              hintText: 'امسح أو اكتب الباركود',
                              prefixIcon: Icon(Icons.qr_code_scanner_rounded),
                            ),
                          );
                          if (narrow) {
                            return Column(children: [categoryField, const SizedBox(height: 14), barcodeField]);
                          }
                          return Row(children: [Expanded(child: categoryField), const SizedBox(width: 12), Expanded(child: barcodeField)]);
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
                          final priceField = TextFormField(
                            controller: _priceController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'سعر البيع (ج.م)',
                              prefixIcon: Icon(Icons.sell_outlined),
                            ),
                          );
                          final costField = TextFormField(
                            controller: _costController,
                            keyboardType: const TextInputType.numberWithOptions(decimal: true),
                            decoration: const InputDecoration(
                              labelText: 'سعر التكلفة (ج.م)',
                              prefixIcon: Icon(Icons.payments_outlined),
                            ),
                          );
                          final thresholdField = TextFormField(
                            controller: _thresholdController,
                            keyboardType: TextInputType.number,
                            inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                            decoration: const InputDecoration(
                              labelText: 'حد التنبيه',
                              prefixIcon: Icon(Icons.notifications_active_outlined),
                            ),
                            validator: (value) {
                              final n = int.tryParse((value ?? '').trim());
                              if (n == null || n <= 0) return 'أدخل رقمًا أكبر من صفر';
                              return null;
                            },
                          );
                          if (narrow) {
                            return Column(children: [
                              priceField,
                              const SizedBox(height: 14),
                              costField,
                              const SizedBox(height: 14),
                              thresholdField,
                            ]);
                          }
                          return Row(children: [
                            Expanded(child: priceField),
                            const SizedBox(width: 12),
                            Expanded(child: costField),
                            const SizedBox(width: 12),
                            Expanded(child: thresholdField),
                          ]);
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
                      const SizedBox(height: 18),
                      Container(
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: palette.surface,
                          borderRadius: BorderRadius.circular(16),
                          border: Border.all(color: palette.border),
                        ),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Row(
                              children: [
                                Expanded(
                                  child: Column(
                                    crossAxisAlignment: CrossAxisAlignment.start,
                                    children: [
                                      Text(
                                        'دفعات المخزون (اختياري)',
                                        style: TextStyle(fontWeight: FontWeight.w800, color: palette.text),
                                      ),
                                      const SizedBox(height: 2),
                                      Text(
                                        'الصرف يخصم من الدفعة الأقرب انتهاءً أولًا (FEFO).',
                                        style: TextStyle(color: palette.muted, fontSize: 12),
                                      ),
                                    ],
                                  ),
                                ),
                                TextButton.icon(
                                  onPressed: _addBatch,
                                  icon: const Icon(Icons.add_rounded, size: 18),
                                  label: const Text('دفعة'),
                                ),
                              ],
                            ),
                            if (_batches.isEmpty)
                              Padding(
                                padding: const EdgeInsets.only(top: 8),
                                child: Text(
                                  'بدون دفعات سيتم استخدام تاريخ الصلاحية العام للدواء.',
                                  style: TextStyle(color: palette.muted, fontSize: 12),
                                ),
                              )
                            else
                              ..._batches.map(
                                (batch) => Padding(
                                  padding: const EdgeInsets.only(top: 8),
                                  child: Row(
                                    children: [
                                      const Icon(Icons.inventory_2_outlined, size: 18, color: AppColors.primary),
                                      const SizedBox(width: 8),
                                      Expanded(
                                        child: Text(
                                          '${batch.expiryDate} • كمية ${batch.quantity}'
                                          '${batch.cost > 0 ? ' • تكلفة ${batch.cost.toStringAsFixed(2)}' : ''}',
                                          style: TextStyle(color: palette.text, fontSize: 13),
                                        ),
                                      ),
                                      IconButton(
                                        onPressed: () => setState(() => _batches.remove(batch)),
                                        icon: const Icon(Icons.close_rounded, size: 18),
                                        color: AppColors.danger,
                                        tooltip: 'حذف الدفعة',
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                          ],
                        ),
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
