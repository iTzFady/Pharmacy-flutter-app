import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:intl/intl.dart';
import 'package:pharmacy/models/audit_log.dart';
import 'package:pharmacy/services/export_service.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/audit_log_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';

class AuditLogScreen extends StatefulWidget {
  const AuditLogScreen({super.key});

  @override
  State<AuditLogScreen> createState() => _AuditLogScreenState();
}

class _AuditLogScreenState extends State<AuditLogScreen> {
  final _searchController = TextEditingController();
  late final AuditLogViewModel _vm;

  @override
  void initState() {
    super.initState();
    _vm = AuditLogViewModel(PharmacyService.instance)..start();
  }

  @override
  void dispose() {
    _searchController.dispose();
    _vm.dispose();
    super.dispose();
  }

  Future<void> _copyCsv() async {
    await Clipboard.setData(ClipboardData(text: ExportService.auditCsv(_vm.filteredItems)));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(const SnackBar(content: Text('تم نسخ سجل النشاط CSV')));
  }

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Scaffold(
      appBar: AppBar(
        title: const Text('سجل النشاط'),
        actions: [
          IconButton(
            onPressed: _copyCsv,
            tooltip: 'نسخ CSV',
            icon: const Icon(Icons.copy_rounded),
          ),
        ],
      ),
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
                            'تتبع كل العمليات',
                            style: TextStyle(fontSize: 18, fontWeight: FontWeight.w800, color: palette.text),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            'سجل بمن أضاف أو عدّل أو صرف أو أرجع أو سوّى المخزون.',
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
                        hintText: 'ابحث في سجل النشاط',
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
                      const Center(child: Text('تعذر تحميل سجل النشاط.'))
                    else if (_vm.items.isEmpty)
                      const EmptyState(
                        icon: Icons.history_rounded,
                        title: 'لا يوجد نشاط بعد',
                        message: 'ستظهر هنا كل عمليات الإضافة والتعديل والصرف والتسوية.',
                      )
                    else if (items.isEmpty)
                      const EmptyState(
                        icon: Icons.search_off_rounded,
                        title: 'لا توجد نتائج',
                        message: 'جرّب كلمة بحث مختلفة.',
                      )
                    else
                      ...items.map((log) => Padding(
                            padding: const EdgeInsets.only(bottom: 10),
                            child: _LogCard(log: log),
                          )),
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

class _LogCard extends StatelessWidget {
  const _LogCard({required this.log});
  final AuditLog log;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final color = switch (log.action) {
      'delete' || 'return' => AppColors.danger,
      'add' || 'import' => AppColors.primary,
      'adjust' => AppColors.warning,
      _ => const Color(0xFF2E6F9E),
    };
    final icon = switch (log.action) {
      'delete' => Icons.delete_outline_rounded,
      'update' => Icons.edit_outlined,
      'dispense' => Icons.outbox_rounded,
      'return' => Icons.assignment_return_outlined,
      'adjust' => Icons.tune_rounded,
      'import' => Icons.download_rounded,
      _ => Icons.add_box_outlined,
    };
    final date = log.createdAt == null ? '' : DateFormat('dd/MM/yyyy HH:mm').format(log.createdAt!);
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: color.withValues(alpha: 0.12),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(icon, color: color, size: 20),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text(
                        log.entityName.isEmpty ? log.actionLabel : '${log.actionLabel} • ${log.entityName}',
                        style: TextStyle(fontWeight: FontWeight.w800, color: palette.text),
                      ),
                    ),
                    if (date.isNotEmpty)
                      Text(date, style: TextStyle(color: palette.muted, fontSize: 11)),
                  ],
                ),
                if (log.details.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(log.details, style: TextStyle(color: palette.muted, fontSize: 13, height: 1.4)),
                ],
                if (log.userEmail.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                    'بواسطة: ${log.userEmail}',
                    style: TextStyle(color: palette.muted, fontSize: 11),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}
