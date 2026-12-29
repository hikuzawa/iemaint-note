import 'package:flutter/material.dart';

import '../theme/app_theme.dart';

class RoomIconHelper {
  RoomIconHelper._();

  static IconData iconForKey(String key) {
    return switch (key) {
      'kitchen' => Icons.water_drop_outlined,
      'bath' => Icons.local_laundry_service_outlined,
      'living' => Icons.chair_outlined,
      'hvac' => Icons.air_rounded,
      'disaster' => Icons.inventory_2_outlined,
      'appliance' => Icons.kitchen_outlined,
      _ => Icons.home_repair_service_outlined,
    };
  }

  static Color tintForKey(String key) {
    return switch (key) {
      'kitchen' => const Color(0xFFEDF4F1),
      'bath' => const Color(0xFFEEF3F7),
      'living' => const Color(0xFFF5F2EC),
      'hvac' => const Color(0xFFEDF4F1),
      'disaster' => const Color(0xFFFDF3EA),
      'appliance' => const Color(0xFFF2F1EE),
      _ => AppColors.surfaceSubtle,
    };
  }

  static Color colorForKey(String key) {
    return switch (key) {
      'kitchen' => AppColors.primary,
      'bath' => const Color(0xFF4F758B),
      'living' => const Color(0xFF7B6B56),
      'hvac' => AppColors.primary,
      'disaster' => AppColors.dueSoon,
      'appliance' => AppColors.textSecondary,
      _ => AppColors.primary,
    };
  }
}

class RoomIconBox extends StatelessWidget {
  const RoomIconBox({
    super.key,
    required this.iconKey,
    this.size = 42,
    this.iconSize = 21,
    this.overrideBg,
    this.overrideColor,
  });

  final String iconKey;
  final double size;
  final double iconSize;
  final Color? overrideBg;
  final Color? overrideColor;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: overrideBg ?? RoomIconHelper.tintForKey(iconKey),
        borderRadius: BorderRadius.circular(12),
      ),
      child: Icon(
        RoomIconHelper.iconForKey(iconKey),
        size: iconSize,
        color: overrideColor ?? RoomIconHelper.colorForKey(iconKey),
      ),
    );
  }
}
