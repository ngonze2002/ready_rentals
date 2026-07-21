import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/user_model.dart';

class NotificationPreferencesScreen extends StatefulWidget {
  const NotificationPreferencesScreen({super.key});

  @override
  State<NotificationPreferencesScreen> createState() =>
      _NotificationPreferencesScreenState();
}

class _NotificationPreferencesScreenState
    extends State<NotificationPreferencesScreen> {
  final _authService = AuthService();
  bool _saving = false;

  Future<void> _togglePref(String key, bool value) async {
    final provider = context.read<AppProvider>();
    final user = provider.currentUser;
    if (user == null) return;

    final updated = Map<String, bool>.from(user.notificationPrefs);
    updated[key] = value;

    setState(() => _saving = true);
    try {
      await _authService.updateUserProfile(user.uid, {
        'notificationPrefs': updated,
      });
      provider.updateCurrentUser(user.copyWith(notificationPrefs: updated));
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Could not update: ${e.toString()}')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AppProvider>().currentUser;
    final prefs = user?.notificationPrefs ?? UserModel.defaultNotificationPrefs;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Notification preferences', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Text(
            'Choose what ReadyRentals should notify you about.',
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
                _prefSwitch(
                  'Chat messages',
                  'New messages from landlords or tenants',
                  prefs['chatMessages'] ?? true,
                      (v) => _togglePref('chatMessages', v),
                ),
                const Divider(height: 0, indent: 16, color: AppColors.border),
                _prefSwitch(
                  'New listings',
                  'Fresh listings near your saved location',
                  prefs['newListings'] ?? true,
                      (v) => _togglePref('newListings', v),
                ),
                const Divider(height: 0, indent: 16, color: AppColors.border),
                _prefSwitch(
                  'Viewing reminders',
                  'Reminders before scheduled viewings',
                  prefs['viewingReminders'] ?? true,
                      (v) => _togglePref('viewingReminders', v),
                ),
                const Divider(height: 0, indent: 16, color: AppColors.border),
                _prefSwitch(
                  'Price drops',
                  'Alerts when a saved listing drops in price',
                  prefs['priceDrops'] ?? false,
                      (v) => _togglePref('priceDrops', v),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _prefSwitch(
      String title, String subtitle, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w500,
                        color: AppColors.textPrimary,
                        fontFamily: 'Inter')),
                const SizedBox(height: 2),
                Text(subtitle,
                    style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter')),
              ],
            ),
          ),
          Switch(
            value: value,
            activeThumbColor: AppColors.brand,
            onChanged: _saving ? null : onChanged,
          ),
        ],
      ),
    );
  }
}