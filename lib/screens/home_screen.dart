import 'dart:async';

import 'package:firebase_auth/firebase_auth.dart';
import 'package:flutter/material.dart';
import 'package:pharmacy/models/app_user.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/screens/add_medicine_screen.dart';
import 'package:pharmacy/screens/audit_log_screen.dart';
import 'package:pharmacy/screens/backup_screen.dart';
import 'package:pharmacy/screens/catalog_import_screen.dart';
import 'package:pharmacy/screens/dispense_screen.dart';
import 'package:pharmacy/screens/prescriptions_screen.dart';
import 'package:pharmacy/screens/reports_screen.dart';
import 'package:pharmacy/screens/requested_medicines_screen.dart';
import 'package:pharmacy/screens/sold_items_screen.dart';
import 'package:pharmacy/screens/stock_adjustment_screen.dart';
import 'package:pharmacy/services/pharmacy_service.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/theme/theme_controller.dart';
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
  UserRole _role = UserRole.admin;
  StreamSubscription<UserRole>? _roleSubscription;

  @override
  void initState() {
    super.initState();
    _ownsViewModel = widget.viewModel == null;
    _vm = widget.viewModel ?? InventoryViewModel(PharmacyService.instance);
    _vm.start();

    final user = _currentUser();
    if (user != null) {
      _roleSubscription = PharmacyService.instance.watchUserRole(user.uid).listen((role) {
        if (!mounted) return;
        setState(() => _role = role);
      });
    }
  }

  @override
  void dispose() {
    _searchController.dispose();
    _roleSubscription?.cancel();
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
    if (!_role.canDeleteInventory) {
      _showSnack('حذف الأدوية متاح للمسؤول فقط.');
      return;
    }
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
    final palette = context.palette;

    return Scaffold(
      body: AppBackground(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
              child: _Header(
                displayName: displayName,
                role: _role,
                onSignOut: _signOut,
              ),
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
                            sliver: SliverToBoxAdapter(
                              child: _QuickActions(onOpen: _openRoute, role: _role),
                            ),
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
                                  hintText: 'ابحث بالاسم أو الكود أو الباركود أو المادة الفعالة',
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
                          const SliverToBoxAdapter(child: SizedBox(height: 12)),
                          SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: horizontal),
                            sliver: SliverToBoxAdapter(
                              child: _FiltersBar(viewModel: _vm),
                            ),
                          ),
                          const SliverToBoxAdapter(child: SizedBox(height: 16)),
                          SliverPadding(
                            padding: EdgeInsets.symmetric(horizontal: horizontal),
                            sliver: SliverToBoxAdapter(
                              child: Row(
                                children: [
                                  Expanded(
                                    child: Text(
                                      'المخزون',
                                      style: TextStyle(
                                        fontSize: 20,
                                        fontWeight: FontWeight.w800,
                                        color: palette.text,
                                      ),
                                    ),
                                  ),
                                  if (_vm.isFromCache) ...[
                                    Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                      decoration: BoxDecoration(
                                        color: palette.warningSoft,
                                        borderRadius: BorderRadius.circular(999),
                                      ),
                                      child: const Row(
                                        mainAxisSize: MainAxisSize.min,
                                        children: [
                                          Icon(Icons.cloud_off_rounded, size: 13, color: AppColors.warning),
                                          SizedBox(width: 4),
                                          Text(
                                            'غير متصل',
                                            style: TextStyle(fontSize: 11, color: AppColors.warning, fontWeight: FontWeight.w700),
                                          ),
                                        ],
                                      ),
                                    ),
                                    const SizedBox(width: 8),
                                  ],
                                  Text(
                                    '${items.length} صنف',
                                    style: TextStyle(fontSize: 13, color: palette.muted, fontWeight: FontWeight.w600),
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
      floatingActionButton: _role.canEditInventory
          ? FloatingActionButton.extended(
              onPressed: () => _openAddMedicine(context),
              icon: const Icon(Icons.add),
              label: const Text('دواء جديد'),
            )
          : null,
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
              action: _role.canEditInventory
                  ? OutlinedButton.icon(
                      onPressed: () => _openAddMedicine(context),
                      icon: const Icon(Icons.add),
                      label: const Text('إضافة دواء'),
                    )
                  : null,
            ),
          ),
        ),
      ];
    }
    if (items.isEmpty) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: SliverToBoxAdapter(
            child: Column(
              children: [
                const EmptyState(
                  icon: Icons.search_off_rounded,
                  title: 'لا توجد نتائج',
                  message: 'جرّب اسم دواء مختلفًا أو ابحث بالكود أو الباركود أو غيّر الفلاتر.',
                ),
                TextButton(
                  onPressed: _vm.resetFilters,
                  child: const Text('إعادة ضبط الفلاتر'),
                ),
              ],
            ),
          ),
        ),
      ];
    }

    final editCallback = _role.canEditInventory ? (Medicine m) => _openEditMedicine(context, m) : null;
    final deleteCallback = _role.canDeleteInventory ? (Medicine m) => _deleteMedicine(m) : null;

    if (isWide) {
      return [
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: horizontal),
          sliver: SliverGrid.builder(
            itemCount: items.length,
            gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: 460,
              mainAxisExtent: 300,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
            ),
            itemBuilder: (context, index) {
              final medicine = items[index];
              return MedicineCard(
                key: ValueKey(medicine.id),
                medicine: medicine,
                onTap: () => _openDispense(context, medicine),
                onEdit: editCallback == null ? null : () => editCallback(medicine),
                onDelete: deleteCallback == null ? null : () => deleteCallback(medicine),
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
                onEdit: editCallback == null ? null : () => editCallback(medicine),
                onDelete: deleteCallback == null ? null : () => deleteCallback(medicine),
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
    if (!_role.canEditInventory) {
      _showSnack('ليس لديك صلاحية إضافة أدوية.');
      return;
    }
    _openRoute(const AddMedicineScreen());
  }

  void _openEditMedicine(BuildContext context, Medicine medicine) {
    if (!_role.canEditInventory) {
      _showSnack('ليس لديك صلاحية تعديل الأدوية.');
      return;
    }
    _openRoute(AddMedicineScreen(medicine: medicine));
  }

  void _openDispense(BuildContext context, Medicine medicine) {
    if (!_role.canEditInventory) {
      _showSnack('ليس لديك صلاحية صرف الأدوية.');
      return;
    }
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
  const _Header({
    required this.displayName,
    required this.role,
    required this.onSignOut,
  });
  final String displayName;
  final UserRole role;
  final VoidCallback onSignOut;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Row(
      children: [
        Container(
          width: 44,
          height: 44,
          decoration: BoxDecoration(
            color: palette.card.withValues(alpha: 0.9),
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: palette.border),
          ),
          child: const Icon(Icons.local_pharmacy_rounded, color: AppColors.primary),
        ),
        const SizedBox(width: 12),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Text(
                    'صيدلية',
                    style: TextStyle(fontSize: 14, color: palette.muted, fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(width: 6),
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                    decoration: BoxDecoration(
                      color: palette.primarySoft,
                      borderRadius: BorderRadius.circular(999),
                    ),
                    child: Text(
                      role.label,
                      style: const TextStyle(fontSize: 11, color: AppColors.primary, fontWeight: FontWeight.w700),
                    ),
                  ),
                ],
              ),
              Text(
                'مرحبًا $displayName',
                style: TextStyle(fontSize: 22, fontWeight: FontWeight.w800, color: palette.text, height: 1.2),
                overflow: TextOverflow.ellipsis,
              ),
            ],
          ),
        ),
        ValueListenableBuilder<ThemeMode>(
          valueListenable: ThemeController.instance,
          builder: (context, mode, _) {
            return IconButton.filledTonal(
              onPressed: ThemeController.instance.toggle,
              tooltip: 'تبديل المظهر',
              icon: Icon(
                mode == ThemeMode.dark ? Icons.light_mode_outlined : Icons.dark_mode_outlined,
              ),
              style: IconButton.styleFrom(
                backgroundColor: palette.card.withValues(alpha: 0.9),
                foregroundColor: palette.text,
              ),
            );
          },
        ),
        const SizedBox(width: 6),
        IconButton.filledTonal(
          onPressed: onSignOut,
          tooltip: 'تسجيل الخروج',
          icon: const Icon(Icons.logout_rounded),
          style: IconButton.styleFrom(
            backgroundColor: palette.card.withValues(alpha: 0.9),
            foregroundColor: palette.text,
          ),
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
    final palette = context.palette;
    return LayoutBuilder(
      builder: (context, constraints) {
        final compact = constraints.maxWidth < 520;
        final gap = compact ? 8.0 : 10.0;
        final cards = [
          _StatCard(
            key: const ValueKey('stat-available'),
            compact: compact,
            label: 'متاح',
            value: '$available',
            color: AppColors.success,
            background: palette.successSoft,
            icon: Icons.check_circle_outline_rounded,
          ),
          _StatCard(
            key: const ValueKey('stat-attention'),
            compact: compact,
            label: 'تنبيه',
            value: '$attention',
            color: AppColors.warning,
            background: palette.warningSoft,
            icon: Icons.warning_amber_rounded,
          ),
          _StatCard(
            key: const ValueKey('stat-out'),
            compact: compact,
            label: 'نفد',
            value: '$outOfStock',
            color: AppColors.danger,
            background: palette.dangerSoft,
            icon: Icons.remove_circle_outline_rounded,
          ),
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
    final palette = context.palette;
    final iconSize = compact ? 28.0 : 34.0;
    return Container(
      padding: EdgeInsets.all(compact ? 10 : 14),
      decoration: BoxDecoration(
        color: palette.card.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(color: palette.border),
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
            child: Text(
              value,
              style: TextStyle(fontSize: compact ? 20 : 24, fontWeight: FontWeight.w800, color: palette.text, height: 1),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(fontSize: compact ? 11 : 12, color: palette.muted),
          ),
        ],
      ),
    );
  }
}

class _QuickActions extends StatelessWidget {
  const _QuickActions({required this.onOpen, required this.role});
  final void Function(Widget screen) onOpen;
  final UserRole role;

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
          _ActionTile(icon: Icons.insights_rounded, label: 'التقارير', color: AppColors.success, onTap: () => onOpen(const ReportsScreen())),
          if (role.canAdjustStock)
            _ActionTile(icon: Icons.tune_rounded, label: 'تسوية المخزون', color: AppColors.warning, onTap: () => onOpen(const StockAdjustmentScreen())),
          if (role.canViewAudit)
            _ActionTile(icon: Icons.history_rounded, label: 'سجل النشاط', color: const Color(0xFF6B5CA5), onTap: () => onOpen(const AuditLogScreen())),
          if (role.canEditInventory)
            _ActionTile(icon: Icons.download_rounded, label: 'كتالوج الأدوية', color: const Color(0xFF2E7D7A), onTap: () => onOpen(const CatalogImportScreen())),
          _ActionTile(icon: Icons.backup_outlined, label: 'نسخ احتياطي', color: const Color(0xFF8A5A44), onTap: () => onOpen(const BackupScreen())),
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
    final palette = context.palette;
    return Padding(
      padding: const EdgeInsetsDirectional.only(end: 10),
      child: Material(
        color: palette.card.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(18),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(18),
          child: Container(
            width: 132,
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(borderRadius: BorderRadius.circular(18), border: Border.all(color: palette.border)),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Icon(icon, color: color, size: 26),
                Text(
                  label,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 14, fontWeight: FontWeight.w700, color: palette.text, height: 1.2),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _FiltersBar extends StatelessWidget {
  const _FiltersBar({required this.viewModel});
  final InventoryViewModel viewModel;

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    final categories = viewModel.categories;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SingleChildScrollView(
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final status in InventoryStatusFilter.values) ...[
                ChoiceChip(
                  label: Text(status.label),
                  selected: viewModel.statusFilter == status,
                  onSelected: (_) => viewModel.setStatusFilter(status),
                ),
                const SizedBox(width: 8),
              ],
            ],
          ),
        ),
        const SizedBox(height: 10),
        Row(
          children: [
            Expanded(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                decoration: BoxDecoration(
                  color: palette.card.withValues(alpha: 0.92),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: palette.border),
                ),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<InventorySort>(
                    value: viewModel.sort,
                    isExpanded: true,
                    icon: const Icon(Icons.sort_rounded),
                    dropdownColor: palette.card,
                    items: [
                      for (final sort in InventorySort.values)
                        DropdownMenuItem(value: sort, child: Text(sort.label, style: TextStyle(fontSize: 13, color: palette.text))),
                    ],
                    onChanged: (value) {
                      if (value != null) viewModel.setSort(value);
                    },
                  ),
                ),
              ),
            ),
            if (categories.isNotEmpty) ...[
              const SizedBox(width: 10),
              Expanded(
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12),
                  decoration: BoxDecoration(
                    color: palette.card.withValues(alpha: 0.92),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(color: palette.border),
                  ),
                  child: DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      value: categories.contains(viewModel.category) ? viewModel.category : '',
                      isExpanded: true,
                      icon: const Icon(Icons.filter_list_rounded),
                      dropdownColor: palette.card,
                      items: [
                        DropdownMenuItem(value: '', child: Text('كل التصنيفات', style: TextStyle(fontSize: 13, color: palette.text))),
                        for (final category in categories)
                          DropdownMenuItem(
                            value: category,
                            child: Text(category, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 13, color: palette.text)),
                          ),
                      ],
                      onChanged: (value) => viewModel.setCategory(value ?? ''),
                    ),
                  ),
                ),
              ),
            ],
          ],
        ),
      ],
    );
  }
}

class _ErrorState extends StatelessWidget {
  const _ErrorState();

  @override
  Widget build(BuildContext context) {
    final palette = context.palette;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: palette.card,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: palette.border),
      ),
      child: Column(
        children: [
          const Icon(Icons.cloud_off_rounded, color: AppColors.danger, size: 36),
          const SizedBox(height: 10),
          Text('تعذر تحميل المخزون', style: TextStyle(fontWeight: FontWeight.w700, fontSize: 16, color: palette.text)),
          const SizedBox(height: 4),
          Text(
            'تحقق من الاتصال أو إعدادات Firebase ثم حاول مرة أخرى.',
            textAlign: TextAlign.center,
            style: TextStyle(color: palette.muted),
          ),
        ],
      ),
    );
  }
}
