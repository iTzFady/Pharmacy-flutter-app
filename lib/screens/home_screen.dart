import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/screens/add_medicine_screen.dart';
import 'package:pharmacy/screens/dispense_screen.dart';
import 'package:pharmacy/screens/prescriptions_screen.dart';
import 'package:pharmacy/screens/requested_medicines_screen.dart';
import 'package:pharmacy/screens/sold_items_screen.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/viewmodels/inventory_view_model.dart';
import 'package:pharmacy/widgets/app_background.dart';
import 'package:pharmacy/widgets/empty_state.dart';
import 'package:pharmacy/widgets/medicine_card.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, this.viewModel, this.displayName});

  /// Optional view model used by screenshot/demo entry points.
  final InventoryViewModel? viewModel;
  final String? displayName;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  late final InventoryViewModel _vm;
  late final bool _ownsViewModel;
  final TextEditingController _searchController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _vm = widget.viewModel ?? InventoryViewModel(PharmacyService.instance);
    _vm.start();
  }

  @override
  void dispose() {
    _searchController.dispose();
    if (_ownsViewModel) _vm.dispose();
    super.dispose();
  }

  User? _currentUser() {
    try {
      return FirebaseAuth.instance.currentUser;
    } catch (_) {
      return null;
    }
  }

  Future<void> _signOut() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تسجيل الخروج'),
        content: const Text('هل تريد تسجيل الخروج من الحساب؟'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('خروج')),
        ],
      ),
    );
    if (confirm == true) {
      await FirebaseAuth.instance.signOut();
    }
  }

  Future<void> _deleteMedicine(Medicine medicine) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('حذف الدواء'),
        content: Text('هل تريد حذف "${medicine.name}" من المخزون؟'),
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
    try {
      await _vm.deleteMedicine(medicine.id);
      if (!mounted) return;
      _showSnack('تم حذف الدواء');
    } catch (_) {
      if (!mounted) return;
      _showSnack('تعذر حذف الدواء. حاول مرة أخرى.');
    }
  }

  void _showSnack(String message) {
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final displayName = widget.displayName ?? _displayName(_currentUser());

    return Scaffold(
      body: AppBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _Header(displayName: displayName, onSignOut: _signOut),
            ),
            Expanded(
              child: ListenableBuilder(
                listenable: _vm,
                builder: (context, _) {
                  final items = _vm.filteredMedicines;
                  return LayoutBuilder(
                    builder: (context, constraints) {
                      final width = constraints.maxWidth;
                      final horizontal = width > 900 ? (width - 900) / 2 + 20 : 20.0;
                      final isWide = width >= 900;
                      return CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: EdgeInsets.fromLTRB(horizontal, 16, horizontal, 0),
                        sliver: SliverToBoxAdapter(
                          child: _StatsRow(
                            available: _vm.availableCount,
                            attention: _vm.attentionCount,
                            outOfStock: _vm.outOfStockCount,
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 18)),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: horizontal),
                        sliver: SliverToBoxAdapter(child: _QuickActions(onOpen: _openRoute)),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 18)),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: horizontal),
                        sliver: SliverToBoxAdapter(
                          child: TextField(
                            controller: _searchController,
                            onChanged: _vm.setQuery,
                            textInputAction: TextInputAction.search,
                            decoration: InputDecoration(
                              hintText: 'ابحث باسم الدواء أو الكود أو المادة الفعالة',
                              prefixIcon: const Icon(Icons.search_rounded),
                              suffixIcon: _vm.query.trim().isEmpty
                                  ? null
                                  : IconButton(
                                      onPressed: () {
                                        _searchController.clear();
                                        _vm.clearQuery();
                                      },
                                      icon: const Icon(Icons.close_rounded),
                                      tooltip: 'مسح',
                                    ),
                            ),
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 18)),
                      SliverPadding(
                        padding: EdgeInsets.symmetric(horizontal: horizontal),
                        sliver: SliverToBoxAdapter(
                          child: Row(
                            children: [
                              const Expanded(
                                child: Text(
                                  'المخزون',
                                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.w800, color: AppColors.text),
                                ),
                              ),
                              Text(
                                '${items.length} صنف',
                                style: const TextStyle(fontSize: 13, color: AppColors.textMuted, fontWeight: FontWeight.w600),
                              ),
                            ],
                          ),
                        ),
                      ),
                      const SliverToBoxAdapter(child: SizedBox(height: 10)),
                      ..._buildContentSlivers(items, horizontal: horizontal, isWide: isWide),
                      const SliverToBoxAdapter(child: SizedBox(height: 100)),
                    ],
                  );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () => _openAddMedicine(context),
        icon: const Icon(Icons.add),
        label: const Text('دواء جديد'),
      ),
    );
  }

  List<Widget> _buildContentSlivers(List<Medicine> items, {required double horizontal, required bool isWide}) {
    if (!_vm.isReady) {
      return const [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.only(top: 48),
            child: Center(child: CircularProgressIndicator()),
          ),
        ),
      ];
    }
    if (_vm.streamError != null) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: const SliverToBoxAdapter(child: _ErrorState()),
        ),
      ];
    }
    if (_vm.medicines.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.inventory_2_outlined,
              title: 'المخزون فارغ',
              message: 'أضف أول دواء ليظهر هنا وتتمكن من إدارته وصرفه.',
              action: OutlinedButton.icon(
                onPressed: () => _openAddMedicine(context),
                icon: const Icon(Icons.add),
                label: const Text('إضافة دواء'),
              ),
            ),
          ),
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: const SliverToBoxAdapter(
            child: EmptyState(
              icon: Icons.search_off_rounded,
              title: 'لا توجد نتائج',
              message: 'جرّب اسم دواء مختلفًا أو ابحث بالكود أو المادة الفعالة.',
            ),
          ),
        ),
      ];
    }

    if (isWide) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: SliverGrid.builder(
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 460,
              mainAxisExtent: 250,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final medicine = items[index];
              return MedicineCard(
                key: ValueKey(medicine.id),
                medicine: medicine,
                onTap: () => _openDispense(context, medicine),
                onEdit: () => _openEditMedicine(context, medicine),
                onDelete: () => _deleteMedicine(medicine),
              );
            },
          ),
        ),
      ];
    }

    return [
      SliverPadding(
        padding: EdgeInsets.symmetric(horizontal: horizontal),
        sliver: SliverList.builder(
          itemCount: items.length,
          itemBuilder: (context, index) {
            final medicine = items[index];
            return Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: MedicineCard(
                key: ValueKey(medicine.id),
                medicine: medicine,
                onTap: () => _openDispense(context, medicine),
                onEdit: () => _openEditMedicine(context, medicine),
                onDelete: () => _deleteMedicine(medicine),
              ),
            );
          },
        ),
      ),
    ];
  }

  void _openRoute(Widget screen) {
    Navigator.push(context, MaterialPageRoute(builder: (_) => screen));
  }

  void _openAddMedicine(BuildContext context) {
    _openRoute(const AddMedicineScreen());
  }

  void _openEditMedicine(BuildContext context, Medicine medicine) {
    _openRoute(AddMedicineScreen(medicine: medicine));
  }

  void _openDispense(BuildContext context, Medicine medicine) {
    _openRoute(DispenseScreen(medicine: medicine));
  }

  String _displayName(User? user) {
    final name = user?.displayName?.trim();
    if (name != null && name.isNotEmpty) return name;
    final email = user?.email?.trim();
    if (email != null && email.isNotEmpty) {
      final part = email.split('@').first;
      if (part.isNotEmpty) return part;
    }
    return 'بك';
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.displayName, required this.onSignOut});
  final String displayName;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: AppColors.border),
          ),
          child: const Icon(Icons.local_pharmacy_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('صيدلية', style: TextStyle(fontSize: 14, color: AppColors.textMuted, fontWeight: FontWeight.w600)),
              Text(
                'مرحبًا $displayName',
                style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: AppColors.text, height: 1.2),
              ),
            ],
          ),
        ),
        IconButton.filledTonal(
          onPressed: onSignOut,
          tooltip: 'تسجيل الخروج',
          icon: const Icon(Icons.logout_rounded),
          style: IconButton.styleFrom(backgroundColor: Colors.white.withValues(alpha: 0.9), foregroundColor: AppColors.text),
        ),
      ],
    );
  }
}

class _StatsRow extends StatelessWidget {
  const _StatsRow({required this.available, required this.attention, required this.outOfStock});
  final int available;
  final int attention;
  final int outOfStock;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final gap = compact ? 8.0 : 10.0;
        final cards = [
          _StatCard(key: const ValueKey('stat-available'), compact: compact, label: 'متاح', value: '$available', color: AppColors.success, background: AppColors.successSoft, icon: Icons.check_circle_outline_rounded),
          _StatCard(key: const ValueKey('stat-attention'), compact: compact, label: 'تنبيه', value: '$attention', color: AppColors.warning, background: AppColors.warningSoft, icon: Icons.warning_amber_rounded),
          _StatCard(key: const ValueKey('stat-out'), compact: compact, label: 'نفد', value: '$outOfStock', color: AppColors.danger, background: AppColors.dangerSoft, icon: Icons.remove_circle_outline_rounded),
        ];
        return Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < cards.length; i++) ...[
              Expanded(child: cards[i]),
              if (i != cards.length - 1) SizedBox(width: gap),
            ],
          ],
        );
      },
    );
  }
}

class _StatCard extends StatelessWidget {
  const _StatCard({
    super.key,
    required this.label,
    required this.value,
    required this.color,
    required this.background,
    required this.icon,
    this.compact = false,
  });
  final String label;
  final String value;
  final Color color;
  final Color background;
  final IconData icon;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final iconSize = compact ? 28.0 : 34.0;
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: AppColors.border),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: iconSize,
            height: iconSize,
            decoration: BoxDecoration(color: background, borderRadius: BorderRadius.circular(compact ? 8 : 10)),
            child: Icon(icon, color: color, size: compact ? 16 : 18),
          ),
          SizedBox(height: compact ? 8 : 10),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: AlignmentDirectional.centerStart,
            child: Text(value, style: TextStyle(fontSize: compact ? 20 : 24, fontWeight: FontWeight.w800, color: AppColors.text, height: 1)),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 11 : 12, color: AppColors.textMuted),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpen});
  final void Function(Widget screen) onOpen;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      height: 104,
      child: ListView(
        scrollDirection: Axis.horizontal,
        children: [
          _ActionTile(icon: Icons.playlist_add_check_rounded, label: 'العلاج المطلوب', color: AppColors.primary, onTap: () => onOpen(const RequestedMedicinesScreen())),
          _ActionTile(icon: Icons.outbox_rounded, label: 'سجل الصرف', color: const Color(0xFF2E6F9E), onTap: () => onOpen(const SoldItemsScreen())),
          _ActionTile(icon: Icons.folder_shared_outlined, label: 'روشتات المرضى', color: const Color(0xFF7A5C2E), onTap: () => onOpen(const PrescriptionsScreen())),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.icon, required this.label, required this.color, required this.onTap});
  final IconData icon;
  final String label;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Material(
        color: Colors.white.withValues(alpha: 0.92),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 132,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 26),
                Text(label, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: AppColors.text, height: 1.2)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16), border: Border.all(color: AppColors.border)),
      child: const Column(
        children: [
          Icon(Icons.cloud_off_rounded, color: AppColors.danger, size: 36),
          SizedBox(height: 10),
          Text('تعذر تحميل المخزون', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16)),
          SizedBox(height: 4),
          Text('تحقق من الاتصال أو إعدادات Firebase ثم حاول مرة أخرى.', textAlign: TextAlign.center, style: TextStyle(color: AppColors.textMuted)),
        ],
      ),
    );
  }
}
