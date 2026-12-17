import 'package:flutter/material.dart';
import 'package:pharmacy/models/sold_medicine.dart';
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
                    hintText: 'ابحث باسم المريض أو الدواء',
                    prefixIcon: const Icon(Icons.search_rounded),
                    suffixIcon: _vm.query.trim().isEmpty ? null : IconButton(onPressed: () { _searchController.clear(); _vm.clearQuery(); }, icon: const Icon(Icons.close_rounded)),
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
                  ...List.generate(items.length, (index) => Padding(padding: const EdgeInsets.only(bottom: 12), child: _SoldCard(item: items[index]))),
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
  const _SoldCard({required this.item});
  final SoldMedicine item;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: Colors.white.withValues(alpha: 0.94), borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text(item.medicineName.isEmpty ? 'دواء' : item.medicineName, style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: AppColors.text))),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(color: AppColors.primarySoft, borderRadius: BorderRadius.circular(999)),
            child: Text('الكمية: ${item.quantity}', style: const TextStyle(color: AppColors.primaryDark, fontWeight: FontWeight.w700, fontSize: 12)),
          ),
        ]),
        if (item.api.isNotEmpty) ...[const SizedBox(height: 2), Text(item.api, style: const TextStyle(color: AppColors.textMuted, fontSize: 13))],
        const SizedBox(height: 12),
        Wrap(spacing: 16, runSpacing: 8, children: [
          _Meta(icon: Icons.person_outline_rounded, text: item.patientName.isEmpty ? 'غير محدد' : item.patientName),
          _Meta(icon: Icons.calendar_today_outlined, text: item.date.isEmpty ? '-' : item.date),
          if (item.code != 0) _Meta(icon: Icons.qr_code_2_outlined, text: item.code.toString()),
        ]),
      ]),
    );
  }
}

class _Meta extends StatelessWidget {
  const _Meta({required this.icon, required this.text});
  final IconData icon;
  final String text;
  @override
  Widget build(BuildContext context) {
    return Row(mainAxisSize: MainAxisSize.min, children: [
      Icon(icon, size: 16, color: AppColors.textMuted),
      const SizedBox(width: 4),
      Text(text, style: const TextStyle(color: AppColors.text, fontSize: 13, fontWeight: FontWeight.w600)),
    ]);
  }
}

class _ErrorBox extends StatelessWidget {
  const _ErrorBox({required this.message});
  final String message;
  @override
  Widget build(BuildContext context) {
    return Container(padding: const EdgeInsets.all(20), decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)), child: Text(message, textAlign: TextAlign.center));
  }
}
