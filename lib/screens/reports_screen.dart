import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/reports_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class ReportsScreen extends StatefulWidget {
  const ReportsScreen({super.key});

  @override
  State<ReportsScreen> createState() => _ReportsScreenState();
}

class _ReportsScreenState extends State<ReportsScreen> {
  late final ReportsViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = ReportsViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _vm.dispose();
    super.dispose();
  }

  Future<void> _copy(String text, String message) async {
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('التقارير والتنبيهات')),
      body: AppBackground(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1060),
            child: ListenableBuilder(
              listenable: _vm,
              builder: (context, _) {
                final palette = context.palette;
                if (!_vm.isReady) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (_vm.streamError != null) {
                  return const Center(child: Text('تعذر تحميل بيانات التقارير.'));
                }
                final reorder = _vm.reorderItems;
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
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'ملخص المبيعات والأرباح',
                            style: TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w800,
                              color: palette.text,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'اختر الفترة ثم راجع الأرقام أو انسخ التقرير كملف CSV.',
                            style: TextStyle(color: palette.muted),
                          ),
                          const SizedBox(height: 12),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final period in ReportPeriod.values)
                                ChoiceChip(
                                  label: Text(period.label),
                                  selected: _vm.period == period,
                                  onSelected: (_) => _vm.setPeriod(period),
                                ),
                            ],
                          ),
                          const SizedBox(height: 14),
                          LayoutBuilder(
                            builder: (context, constraints) {
                              final cards = [
                                _SummaryCard(
                                  label: 'إجمالي المبيعات',
                                  value: '${_vm.totalRevenue.toStringAsFixed(2)} ج.م',
                                  icon: Icons.payments_outlined,
                                  color: AppColors.primary,
                                ),
                                _SummaryCard(
                                  label: 'صافي الربح',
                                  value: '${_vm.profit.toStringAsFixed(2)} ج.م',
                                  icon: Icons.trending_up_rounded,
                                  color: AppColors.success,
                                ),
                                _SummaryCard(
                                  label: 'عدد العمليات',
                                  value: '${_vm.transactionCount}',
                                  icon: Icons.receipt_long_outlined,
                                  color: const Color(0xFF2E6F9E),
                                ),
                                _SummaryCard(
                                  label: 'الكميات المصروفة',
                                  value: '${_vm.itemsSold}',
                                  icon: Icons.medication_outlined,
                                  color: AppColors.warning,
                                ),
                              ];
                              if (constraints.maxWidth < 560) {
                                return Column(
                                  children: [
                                    for (var i = 0; i < cards.length; i++) ...[
                                      cards[i],
                                      if (i != cards.length - 1) const SizedBox(height: 10),
                                    ],
                                  ],
                                );
                              }
                              return Row(
                                children: [
                                  for (var i = 0; i < cards.length; i++) ...[
                                    Expanded(child: cards[i]),
                                    if (i != cards.length - 1) const SizedBox(width: 10),
                                  ],
                                ],
                              );
                            },
                          ),
                          const SizedBox(height: 14),
                          Wrap(
                            spacing: 10,
                            runSpacing: 10,
                            children: [
                              OutlinedButton.icon(
                                onPressed: () => _copy(
                                  _vm.exportSalesCsv(),
                                  'تم نسخ تقرير المبيعات CSV',
                                ),
                                icon: const Icon(Icons.table_chart_outlined),
                                label: const Text('نسخ تقرير المبيعات CSV'),
                              ),
                              OutlinedButton.icon(
                                onPressed: () => _copy(
                                  _vm.exportMedicinesCsv(),
                                  'تم نسخ تقرير المخزون CSV',
                                ),
                                icon: const Icon(Icons.inventory_2_outlined),
                                label: const Text('نسخ تقرير المخزون CSV'),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'الأكثر مبيعًا',
                      icon: Icons.star_outline_rounded,
                      child: _vm.topMedicines.isEmpty
                          ? Text('لا توجد مبيعات في هذه الفترة.', style: TextStyle(color: palette.muted))
                          : Column(
                              children: [
                                for (final item in _vm.topMedicines)
                                  Padding(
                                    padding: const EdgeInsets.only(bottom: 10),
                                    child: Row(
                                      children: [
                                        Expanded(
                                          child: Text(
                                            item.name,
                                            style: TextStyle(fontWeight: FontWeight.w700, color: palette.text),
                                          ),
                                        ),
                                        const SizedBox(width: 8),
                                        Text(
                                          '${item.quantity} وحدة • ${item.revenue.toStringAsFixed(2)} ج.م',
                                          style: TextStyle(color: palette.muted, fontSize: 12),
                                        ),
                                      ],
                                    ),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 16),
                    _SectionCard(
                      title: 'تنبيهات المخزون وإعادة الطلب',
                      icon: Icons.notifications_active_outlined,
                      trailing: reorder.isEmpty
                          ? null
                          : TextButton.icon(
                              onPressed: () => _copy(
                                _vm.exportReorderCsv(),
                                'تم نسخ قائمة إعادة الطلب CSV',
                              ),
                              icon: const Icon(Icons.copy_rounded, size: 18),
                              label: const Text('نسخ CSV'),
                            ),
                      child: reorder.isEmpty
                          ? const EmptyState(
                              icon: Icons.verified_outlined,
                              title: 'المخزون في حالة جيدة',
                              message: 'لا توجد أصناف منخفضة أو منتهية أو قاربت على الانتهاء.',
                            )
                          : Column(
                              children: [
                                Wrap(
                                  spacing: 8,
                                  runSpacing: 8,
                                  children: [
                                    _AlertChip(label: 'نفد: ${_vm.outOfStockItems.length}', color: AppColors.danger),
                                    _AlertChip(label: 'كمية منخفضة: ${_vm.lowStockItems.length}', color: AppColors.warning),
                                    _AlertChip(label: 'قارب على الانتهاء: ${_vm.expiringItems.length}', color: AppColors.warning),
                                    _AlertChip(label: 'منتهي الصلاحية: ${_vm.expiredItems.length}', color: AppColors.danger),
                                  ],
                                ),
                                const SizedBox(height: 12),
                                for (final medicine in reorder)
                                  _ReorderRow(
                                    medicine: medicine,
                                    suggestedQuantity: _vm.suggestedOrderQuantity(medicine),
                                  ),
                              ],
                            ),
                    ),
                    const SizedBox(height: 100),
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

class _SummaryCard extends StatelessWidget {
  const _SummaryCard({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 22),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(label, style: TextStyle(fontSize: 12, color: palette.muted)),
                const SizedBox(height: 2),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: Text(
                    value,
                    style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _SectionCard extends StatelessWidget {
  const _SectionCard({
    required this.title,
    required this.icon,
    required this.child,
    this.trailing,
  });

  final String title;
  final IconData icon;
  final Widget child;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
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
              Icon(icon, color: AppColors.primary),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  title,
                  style: TextStyle(fontSize: 17, fontWeight: FontWeight.w800, color: palette.text),
                ),
              ),
              if (trailing != null) trailing!,
            ],
          ),
          const SizedBox(height: 12),
          child,
        ],
      ),
    );
  }
}

class _AlertChip extends StatelessWidget {
  const _AlertChip({required this.label, required this.color});
  final String label;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.12),
        borderRadius: BorderRadius.circular(999),
        border: Border.all(color: color.withValues(alpha: 0.25)),
      ),
      child: Text(
        label,
        style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w700),
      ),
    );
  }
}

class _ReorderRow extends StatelessWidget {
  const _ReorderRow({required this.medicine, required this.suggestedQuantity});
  final Medicine medicine;
  final int suggestedQuantity;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final urgent = medicine.isOutOfStock || medicine.isExpired;
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: palette.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: urgent ? AppColors.danger.withValues(alpha: 0.3) : palette.border),
      ),
      child: Row(
        children: [
          Icon(
            urgent ? Icons.error_outline_rounded : Icons.inventory_2_outlined,
            color: urgent ? AppColors.danger : AppColors.warning,
          ),
          const SizedBox(width: 10),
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
                  [
                    'المتبقي: ${medicine.remaining}',
                    'حد التنبيه: ${medicine.lowStockThreshold}',
                    if (medicine.expiryDate.isNotEmpty) 'الصلاحية: ${medicine.expiryDate}',
                    if (medicine.isExpired) 'منتهي الصلاحية',
                  ].join(' • '),
                  style: TextStyle(color: palette.muted, fontSize: 12),
                ),
              ],
            ),
          ),
          const SizedBox(width: 8),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: palette.primarySoft,
              borderRadius: BorderRadius.circular(999),
            ),
            child: Text(
              'اطلب $suggestedQuantity',
              style: const TextStyle(color: AppColors.primary, fontSize: 12, fontWeight: FontWeight.w700),
            ),
          ),
        ],
      ),
    );
  }
}
