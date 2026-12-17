import 'package:flutter/material.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/prescriptions_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class PrescriptionsScreen extends StatefulWidget {
  const PrescriptionsScreen({super.key});

  @override
  State<PrescriptionsScreen> createState() => _PrescriptionsScreenState();
}

class _PrescriptionsScreenState extends State<PrescriptionsScreen> {
  final _searchController = TextEditingController();
  late final PrescriptionsViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = PrescriptionsViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(title: const Text('روشتات المرضى')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 980),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final groups = _vm.groups;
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'سجل المرضى',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'يعرض الأدوية التي تم صرفها لكل مريض، مجمعة باسم المريض.',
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
                        hintText: 'ابحث باسم المريض أو الدواء',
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
                    const SizedBox(height: 12),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: [
                        for (final period in PrescriptionPeriod.values)
                          ChoiceChip(
                            label: Text(period.label),
                            selected: _vm.period == period,
                            onSelected: (_) => _vm.setPeriod(period),
                          ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    if (!_vm.isReady)
                      const Padding(padding: EdgeInsets.only(top: 48), child: Center(child: CircularProgressIndicator()))
                    else if (_vm.streamError != null)
                      const Center(child: Text('تعذر تحميل البيانات.'))
                    else if (!_vm.hasData)
                      const EmptyState(
                        icon: Icons.folder_shared_outlined,
                        title: 'لا توجد روشتات بعد',
                        message: 'عندما يتم صرف دواء لمريض سيظهر اسمه وسجل صرفه هنا.',
                      )
                    else if (groups.isEmpty)
                      const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'لا توجد نتائج',
                        message: 'جرّب اسم مريض أو دواء مختلف أو فترة زمنية أخرى.',
                      )
                    else
                      ...groups.map((entry) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _PatientCard(entry: entry))),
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

class _PatientCard extends StatelessWidget {
  const _PatientCard({required this.entry});
  final PatientPrescriptionGroup entry;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.96),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
      ),
      child: Theme(
        data: Theme.of(context).copyWith(dividerColor: Colors.transparent),
        child: ExpansionTile(
          tilePadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
          childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
          leading: Container(
            width: 42,
            height: 42,
            decoration: BoxDecoration(color: palette.primarySoft, borderRadius: BorderRadius.circular(12)),
            child: const Icon(Icons.person_outline_rounded, color: AppColors.primary),
          ),
          title: Text(entry.patientName, style: TextStyle(fontWeight: FontWeight.w800, color: palette.text)),
          subtitle: Text(
            '${entry.items.length} صنف • إجمالي الكمية ${entry.totalQuantity}',
            style: TextStyle(color: palette.muted, fontSize: 12),
          ),
          children: [
            Divider(color: palette.border),
            ...entry.items.map(
              (item) => Padding(
                padding: const EdgeInsets.only(top: 10),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Padding(
                      padding: EdgeInsets.only(top: 4),
                      child: Icon(Icons.medication_outlined, size: 18, color: AppColors.primary),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            item.medicineName.isEmpty ? 'دواء' : item.medicineName,
                            style: TextStyle(fontWeight: FontWeight.w700, color: palette.text),
                          ),
                          Text(
                            [
                              item.date,
                              'الكمية: ${item.quantity}',
                              if (item.returned) 'مرتجع',
                            ].where((e) => e.trim().isNotEmpty).join(' • '),
                            style: TextStyle(color: palette.muted, fontSize: 12),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
