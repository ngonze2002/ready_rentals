import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/property_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/chat_model.dart';
import '../../../models/property_model.dart';
import '../../../widgets/common_widgets.dart';

class NotificationsScreen extends StatefulWidget {
  const NotificationsScreen({super.key});

  @override
  State<NotificationsScreen> createState() => _NotificationsScreenState();
}

class _NotificationsScreenState extends State<NotificationsScreen> {
  final _chatService = ChatService();
  final _propertyService = PropertyService();

  Future<void> _markAllRead(String uid) async {
    final chats = await _chatService.userChats(uid).first;
    for (final chat in chats) {
      if ((chat.unreadCounts[uid] ?? 0) > 0) {
        await _chatService.markRead(chatId: chat.id, currentUserId: uid);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<AppProvider>();
    final uid = provider.currentUser?.uid ?? '';
    final county = provider.currentCounty;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Notifications', style: AppText.h4),
        actions: [
          TextButton(
            onPressed: uid.isEmpty ? null : () => _markAllRead(uid),
            child: const Text('Mark all read',
                style: TextStyle(
                    color: AppColors.brand,
                    fontSize: 13,
                    fontFamily: 'Inter')),
          ),
          IconButton(
            tooltip: 'Preferences',
            icon: const Icon(Icons.tune_rounded,
                size: 20, color: AppColors.textSecondary),
            onPressed: () => Navigator.pushNamed(
                context, AppRoutes.notificationPreferences),
          ),
        ],
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: uid.isEmpty
          ? const Center(
          child: Text('Please sign in to see your notifications.',
              style: TextStyle(
                  color: AppColors.textMuted, fontFamily: 'Inter')))
          : StreamBuilder<List<ChatModel>>(
        stream: _chatService.userChats(uid),
        builder: (context, chatSnap) {
          return StreamBuilder<List<PropertyModel>>(
            stream: _propertyService.feedProperties(
                county: county, limit: 10),
            builder: (context, propSnap) {
              if (chatSnap.connectionState == ConnectionState.waiting &&
                  !chatSnap.hasData) {
                return const Center(
                    child: CircularProgressIndicator(
                        color: AppColors.brand));
              }

              final items = _buildFeed(
                uid,
                chatSnap.data ?? [],
                propSnap.data ?? [],
              );

              if (items.isEmpty) {
                return const EmptyState(
                  icon: Icons.notifications_none_rounded,
                  title: 'No notifications yet',
                  message:
                  'Messages, viewing reminders and new listings near you will show up here.',
                );
              }

              return ListView.separated(
                padding: const EdgeInsets.symmetric(vertical: 8),
                itemCount: items.length,
                separatorBuilder: (_, __) =>
                const Divider(height: 0, color: AppColors.border),
                itemBuilder: (_, i) => _FeedTile(item: items[i]),
              );
            },
          );
        },
      ),
    );
  }

  List<_FeedItem> _buildFeed(
      String uid,
      List<ChatModel> chats,
      List<PropertyModel> properties,
      ) {
    final items = <_FeedItem>[];

    for (final chat in chats) {
      final isTenant = uid == chat.tenantId;
      final otherName = isTenant ? chat.landlordName : chat.tenantName;
      final unread = (chat.unreadCounts[uid] ?? 0) > 0;

      // Message notification
      if (chat.lastMessage.isNotEmpty) {
        items.add(_FeedItem(
          icon: Icons.message_rounded,
          iconColor: AppColors.brand,
          title: 'New message from $otherName',
          body: chat.lastMessage,
          time: chat.lastMessageAt,
          unread: unread,
          onTap: (context) {
            if (unread) {
              _chatService.markRead(chatId: chat.id, currentUserId: uid);
            }
            Navigator.pushNamed(context, AppRoutes.chat, arguments: chat.id);
          },
        ));
      }

      // Viewing reminder
      if (chat.isViewingScheduled &&
          chat.viewingDate != null &&
          chat.viewingDate!.isAfter(
              DateTime.now().subtract(const Duration(days: 1)))) {
        items.add(_FeedItem(
          icon: Icons.calendar_today_rounded,
          iconColor: AppColors.accent,
          title: 'Viewing reminder',
          body:
          '${chat.propertyTitle} · ${DateFormat('EEE d MMM, h:mm a').format(chat.viewingDate!)}',
          time: chat.viewingDate!,
          unread: false,
          onTap: (context) =>
              Navigator.pushNamed(context, AppRoutes.chat, arguments: chat.id),
        ));
      }
    }

    // New listings near the user (skip their own listings)
    final rentFmt = NumberFormat('#,##0', 'en_KE');
    for (final p in properties) {
      if (p.landlordId == uid) continue;
      if (DateTime.now().difference(p.createdAt).inDays > 7) continue;

      items.add(_FeedItem(
        icon: Icons.home_rounded,
        iconColor: AppColors.success,
        title: 'New listing in ${p.estate.isNotEmpty ? p.estate : p.town}',
        body: '${p.title} · KSh ${rentFmt.format(p.rent)}/mo',
        time: p.createdAt,
        unread: false,
        onTap: (context) => Navigator.pushNamed(
            context, AppRoutes.propertyDetail,
            arguments: p),
      ));
    }

    items.sort((a, b) => b.time.compareTo(a.time));
    return items;
  }
}

class _FeedTile extends StatelessWidget {
  final _FeedItem item;
  const _FeedTile({required this.item});

  String _formatTime(DateTime t) {
    final now = DateTime.now();
    final diff = now.difference(t);
    if (diff.inMinutes < 1) return 'now';
    if (diff.inMinutes < 60) return '${diff.inMinutes}m ago';
    if (diff.inHours < 24) return '${diff.inHours}h ago';
    if (diff.inDays < 2) return 'Yesterday';
    if (diff.inDays < 7) return '${diff.inDays}d ago';
    return DateFormat('d MMM').format(t);
  }

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: () => item.onTap(context),
      behavior: HitTestBehavior.opaque,
      child: Container(
        color: item.unread ? AppColors.brandLight : Colors.transparent,
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Container(
              width: 44,
              height: 44,
              decoration: BoxDecoration(
                color: item.iconColor.withValues(alpha: 0.12),
                shape: BoxShape.circle,
              ),
              child: Icon(item.icon, size: 20, color: item.iconColor),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(item.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                                fontSize: 13,
                                fontWeight: item.unread
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: AppColors.textPrimary,
                                fontFamily: 'Inter')),
                      ),
                      if (item.unread)
                        Container(
                          width: 8,
                          height: 8,
                          decoration: const BoxDecoration(
                            color: AppColors.brand,
                            shape: BoxShape.circle,
                          ),
                        ),
                    ],
                  ),
                  const SizedBox(height: 3),
                  Text(item.body,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          fontFamily: 'Inter'),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis),
                  const SizedBox(height: 5),
                  Text(_formatTime(item.time),
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter')),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _FeedItem {
  final IconData icon;
  final Color iconColor;
  final String title;
  final String body;
  final DateTime time;
  final bool unread;
  final void Function(BuildContext context) onTap;

  _FeedItem({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.body,
    required this.time,
    required this.unread,
    required this.onTap,
  });
}