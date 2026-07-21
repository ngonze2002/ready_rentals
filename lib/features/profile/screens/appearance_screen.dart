import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/theme_controller.dart';

class AppearanceScreen extends StatelessWidget {
  const AppearanceScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final controller = context.watch<ThemeController>();

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Appearance', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Choose how ReadyRentals looks on this device.',
            style: const TextStyle(
                fontSize: 13, color: AppColors.textMuted, fontFamily: 'Inter'),
          ),
          const SizedBox(height: 16),
          Container(
            decoration: BoxDecoration(
              color: AppColors.white,
              borderRadius: BorderRadius.circular(AppRadius.md),
              border: Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Column(
              children: [
                _modeTile(
                  context,
                  title: 'Light',
                  subtitle: 'Bright theme for daytime use',
                  icon: Icons.light_mode_rounded,
                  mode: ThemeMode.light,
                  current: controller.mode,
                  onTap: () => controller.setMode(ThemeMode.light),
                ),
                const Divider(height: 0, indent: 16, color: AppColors.border),
                _modeTile(
                  context,
                  title: 'Dark',
                  subtitle: 'Dimmed theme, easier at night',
                  icon: Icons.dark_mode_rounded,
                  mode: ThemeMode.dark,
                  current: controller.mode,
                  onTap: () => controller.setMode(ThemeMode.dark),
                ),
                const Divider(height: 0, indent: 16, color: AppColors.border),
                _modeTile(
                  context,
                  title: 'System default',
                  subtitle: 'Match your device settings',
                  icon: Icons.settings_suggest_rounded,
                  mode: ThemeMode.system,
                  current: controller.mode,
                  onTap: () => controller.setMode(ThemeMode.system),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _modeTile(
      BuildContext context, {
        required String title,
        required String subtitle,
        required IconData icon,
        required ThemeMode mode,
        required ThemeMode current,
        required VoidCallback onTap,
      }) {
    final selected = mode == current;
    return ListTile(
      leading: Icon(icon,
          color: selected ? AppColors.brand : AppColors.textSecondary,
          size: 22),
      title: Text(title,
          style: TextStyle(
              fontSize: 14,
              fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              color: selected ? AppColors.brand : AppColors.textPrimary,
              fontFamily: 'Inter')),
      subtitle: Text(subtitle,
          style: const TextStyle(
              fontSize: 12, color: AppColors.textMuted, fontFamily: 'Inter')),
      trailing: selected
          ? const Icon(Icons.check_circle_rounded,
          color: AppColors.brand, size: 20)
          : null,
      onTap: onTap,
    );
  }
}