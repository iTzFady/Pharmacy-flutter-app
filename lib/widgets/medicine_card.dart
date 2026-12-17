
import 'package:flutter/material.dart';
import 'package:pharmacy/models/medicine.dart';
import 'package:pharmacy/theme/app_theme.dart';
import 'package:pharmacy/widgets/status_pill.dart';

class MedicineCard extends StatelessWidget {
  const MedicineCard({
    super.key,
    required this.medicine,
    required this.onTap,
    this.onEdit,
    this.onDelete,
  });

  final Medicine medicine;
  final VoidCallback onTap;
  final VoidCallback? onEdit;
  final VoidCallback? onDelete;

  @override
  Widget build(BuildContext context) {
    final status = _status();
    return Material(
      color: Colors.white,
      borderRadius: BorderRadius.circular(18),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.border),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 44,
                    height: 44,
                    decoration: BoxDecoration(
                      color: status.backgroundColor,
                      borderRadius: BorderRadius.circular(12),
                    ),
                    child: Icon(Icons.medication_outlined, color: status.color),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          medicine.name.isEmpty ? 'دواء بدون اسم' : medicine.name,
                          style: const TextStyle(
                            fontSize: 17,
                            fontWeight: FontWeight.w700,
                            color: AppColors.text,
                            height: 1.2,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          medicine.api.isEmpty ? 'بدون مادة فعالة' : medicine.api,
                          style: const TextStyle(
                            fontSize: 13,
                            color: AppColors.textMuted,
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 8),
                  StatusPill(
                    label: status.label,
                    color: status.color,
                    backgroundColor: status.backgroundColor,
                  ),
                ],
              ),
              const SizedBox(height: 14),
              const Divider(),
              const SizedBox(height: 12),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  _InfoChip(
                    icon: Icons.inventory_2_outlined,
                    label: 'المتبقي',
                    value: '${medicine.remaining}',
                  ),
                  _InfoChip(
                    icon: Icons.event_outlined,
                    label: 'الصلاحية',
                    value: medicine.expiryDate.isEmpty ? '-' : medicine.expiryDate,
                  ),
                  _InfoChip(
                    icon: Icons.qr_code_2_outlined,
                    label: 'الكود',
                    value: medicine.code == 0 ? '-' : medicine.code.toString(),
                  ),
                ],
              ),
              if (onEdit != null || onDelete != null) ...[
                const SizedBox(height: 10),
                Row(
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    if (onEdit != null)
                      TextButton.icon(
                        onPressed: onEdit,
                        icon: const Icon(Icons.edit_outlined, size: 18),
                        label: const Text('تعديل'),
                      ),
                    if (onDelete != null)
                      TextButton.icon(
                        onPressed: onDelete,
                        icon: const Icon(Icons.delete_outline, size: 18),
                        label: const Text('حذف'),
                        style: TextButton.styleFrom(foregroundColor: AppColors.danger),
                      ),
                  ],
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  _StockStatus _status() {
    if (medicine.isOutOfStock) {
      return const _StockStatus(
        label: 'نفد المخزون',
        color: AppColors.danger,
        backgroundColor: AppColors.dangerSoft,
      );
    }
    if (medicine.isExpired) {
      return const _StockStatus(
        label: 'منتهي الصلاحية',
        color: AppColors.danger,
        backgroundColor: AppColors.dangerSoft,
      );
    }
    if (medicine.isExpiringSoon) {
      return const _StockStatus(
        label: 'قارب على الانتهاء',
        color: AppColors.warning,
        backgroundColor: AppColors.warningSoft,
      );
    }
    if (medicine.isLowStock) {
      return const _StockStatus(
        label: 'كمية منخفضة',
        color: AppColors.warning,
        backgroundColor: AppColors.warningSoft,
      );
    }
    return const _StockStatus(
      label: 'متاح',
      color: AppColors.success,
      backgroundColor: AppColors.successSoft,
    );
  }
}

class _StockStatus {
  const _StockStatus({
    required this.label,
    required this.color,
    required this.backgroundColor,
  });
  final String label;
  final Color color;
  final Color backgroundColor;
}

class _InfoChip extends StatelessWidget {
  const _InfoChip({
    required this.icon,
    required this.label,
    required this.value,
  });

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 16, color: AppColors.textMuted),
        const SizedBox(width: 4),
        Text(
          '$label: ',
          style: const TextStyle(fontSize: 12, color: AppColors.textMuted),
        ),
        Text(
          value,
          style: const TextStyle(
            fontSize: 12,
            fontWeight: FontWeight.w700,
            color: AppColors.text,
          ),
        ),
      ],
    );
  }
}
