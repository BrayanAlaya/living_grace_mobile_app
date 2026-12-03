import 'package:flutter/material.dart';

import '../core/theme/app_colors.dart';
import '../presentation/widgets/feature_page.dart';
import 'equipment.dart';

Color equipmentStatusColor(EquipmentStatus status) {
  return switch (status) {
    EquipmentStatus.available => AppColors.success,
    EquipmentStatus.borrowed => AppColors.accent,
    EquipmentStatus.maintenance => AppColors.warning,
    EquipmentStatus.retired => AppColors.label,
  };
}

class EquipmentStatusChip extends StatelessWidget {
  const EquipmentStatusChip({super.key, required this.status});

  final EquipmentStatus status;

  @override
  Widget build(BuildContext context) {
    return FeatureChip(
      label: status.label,
      color: equipmentStatusColor(status),
    );
  }
}

String formatLoanWhen(DateTime date) {
  final local = date.toLocal();
  final month = local.month.toString().padLeft(2, '0');
  final day = local.day.toString().padLeft(2, '0');
  final hour = local.hour.toString().padLeft(2, '0');
  final minute = local.minute.toString().padLeft(2, '0');
  return '$day/$month/${local.year} $hour:$minute';
}
