import 'package:flutter/material.dart';
import 'package:intl/intl.dart';
import 'package:provider/provider.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';

import '../../../core/theme/app_theme.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/services/chat_service.dart';
import '../../../core/services/auth_service.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/chat_model.dart';
import '../../../models/property_model.dart';
import '../../../models/user_model.dart';

class ChatScreen extends StatefulWidget {
  const ChatScreen({super.key});

  @override
  State<ChatScreen> createState() => _ChatScreenState();
}

class _ChatScreenState extends State<ChatScreen> {
  final _chatService = ChatService();
  final _authService = AuthService();
  final _msgCtrl = TextEditingController();
  final _scrollCtrl = ScrollController();

  String? _chatId;
  bool _loading = true;
  String? _error;
  late String _currentUserId;

  String? _otherName;
  String? _otherPhone;
  bool _initialized = false;

  // Role tracking for viewing confirmation
  String? _landlordId;
  String? _tenantId;
  bool get _isLandlord => _currentUserId == _landlordId;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();

    if (_initialized) return;
    _initialized = true;

    _currentUserId = context.read<AppProvider>().currentUser!.uid;
    _initChat();
  }

  Future<void> _initChat() async {
    final args = ModalRoute.of(context)?.settings.arguments;

    if (args == null) {
      setState(() => _loading = false);
      return;
    }

    try {
      // -- Opening an existing chat from ChatList --
      if (args is String) {
        _chatId = args;

        final chat = await _chatService.getChat(args);
        if (chat == null) {
          throw Exception("Chat not found.");
        }

        _landlordId = chat.landlordId;
        _tenantId = chat.tenantId;

        final isTenant = _currentUserId == chat.tenantId;
        final otherUid = isTenant ? chat.landlordId : chat.tenantId;
        final otherNameFromChat =
        isTenant ? chat.landlordName : chat.tenantName;

        await _chatService.markRead(
          chatId: _chatId!,
          currentUserId: _currentUserId,
        );

        if (!mounted) return;

        setState(() {
          _otherName = otherNameFromChat;
          _loading = false;
        });

        _loadOtherPhone(otherUid);
        return;
      }

      // -- Opening from Property Details --
      if (args is! PropertyModel) {
        throw Exception("Invalid chat arguments.");
      }

      final currentUser = context.read<AppProvider>().currentUser!;

      final landlordDoc = await FirebaseFirestore.instance
          .collection(AppStrings.usersCollection)
          .doc(args.landlordId)
          .get();

      if (!landlordDoc.exists) {
        throw Exception("Landlord not found.");
      }

      final landlord = UserModel.fromMap(
        landlordDoc.data()!,
        landlordDoc.id,
      );

      _landlordId = landlord.uid;
      _tenantId = currentUser.uid;

      final chatId = await _chatService.getOrCreateChat(
        tenant: currentUser,
        landlord: landlord,
        property: args,
      );

      await _chatService.markRead(
        chatId: chatId,
        currentUserId: currentUser.uid,
      );

      if (!mounted) return;

      setState(() {
        _chatId = chatId;
        _otherName = landlord.fullName;
        _otherPhone = landlord.phone;
        _loading = false;
      });
    } catch (e, stack) {
      debugPrint("Chat init error: $e");
      debugPrint(stack.toString());

      if (!mounted) return;

      setState(() => _loading = false);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  Future<void> _loadOtherPhone(String otherUid) async {
    final other = await _authService.getUserProfile(otherUid);
    if (!mounted || other == null) return;
    setState(() => _otherPhone = other.phone);
  }

  Future<void> _callOtherParty() async {
    if (_otherPhone == null || _otherPhone!.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Phone number unavailable.')),
      );
      return;
    }
    final uri = Uri.parse('tel:$_otherPhone');
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri);
    } else if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to make phone call.')),
      );
    }
  }

  Future<void> _sendMessage() async {
    final text = _msgCtrl.text.trim();
    if (text.isEmpty || _chatId == null) return;

    try {
      await _chatService.sendMessage(
        chatId: _chatId!,
        senderId: _currentUserId,
        text: text,
      );
      _msgCtrl.clear();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(e.toString())),
      );
    }
  }

  void _showViewingPicker() {
    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = const TimeOfDay(hour: 10, minute: 0);

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setB) => Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Schedule a viewing', style: AppText.h3),
              const SizedBox(height: 8),
              const Text(
                'Pick a date and time to visit the property.',
                style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                ),
              ),
              const SizedBox(height: 20),

              // Date picker
              CalendarDatePicker(
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 60)),
                onDateChanged: (d) => setB(() => selectedDate = d),
              ),

              const SizedBox(height: 8),

              // Time picker
              Row(
                children: [
                  const Icon(
                    Icons.access_time_rounded,
                    size: 18,
                    color: AppColors.brand,
                  ),
                  const SizedBox(width: 8),
                  Text(
                    'Time',
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: AppColors.textPrimary,
                      fontFamily: 'Inter',
                    ),
                  ),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: selectedTime,
                        builder: (context, child) {
                          return Theme(
                            data: Theme.of(context).copyWith(
                              timePickerTheme: TimePickerThemeData(
                                backgroundColor: AppColors.white,
                                hourMinuteShape: RoundedRectangleBorder(
                                  borderRadius: BorderRadius.circular(12),
                                ),
                              ),
                            ),
                            child: child!,
                          );
                        },
                      );
                      if (picked != null) {
                        setB(() => selectedTime = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 16,
                        vertical: 10,
                      ),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius: BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        selectedTime.format(ctx),
                        style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.brand,
                          fontFamily: 'Inter',
                        ),
                      ),
                    ),
                  ),
                ],
              ),

              const SizedBox(height: 24),

              ElevatedButton(
                onPressed: () {
                  if (_chatId != null) {
                    final viewingDateTime = DateTime(
                      selectedDate.year,
                      selectedDate.month,
                      selectedDate.day,
                      selectedTime.hour,
                      selectedTime.minute,
                    );

                    _chatService.scheduleViewing(
                      chatId: _chatId!,
                      senderId: _currentUserId,
                      viewingDate: viewingDateTime,
                    );
                  }
                  Navigator.pop(context);
                },
                child: const Text('Send viewing request'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  @override
  void dispose() {
    _msgCtrl.dispose();
    _scrollCtrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final args = ModalRoute.of(context)?.settings.arguments;
    final propertyTitle = args is PropertyModel ? args.title : 'Chat';

    return Scaffold(
      backgroundColor: AppColors.bg,
      resizeToAvoidBottomInset: true,
      appBar: PreferredSize(
        preferredSize: const Size.fromHeight(60),
        child: Container(
          color: AppColors.white,
          child: SafeArea(
            bottom: false,
            child: Padding(
              padding:
              const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
              child: Row(
                children: [
                  IconButton(
                    icon: const Icon(Icons.arrow_back_ios_new_rounded,
                        size: 18),
                    onPressed: () => Navigator.pop(context),
                  ),
                  Container(
                    width: 38,
                    height: 38,
                    decoration: const BoxDecoration(
                      color: AppColors.brandLight,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.person_rounded,
                      color: AppColors.brand,
                      size: 20,
                    ),
                  ),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        _loading
                            ? Container(
                          width: 100,
                          height: 13,
                          decoration: BoxDecoration(
                            color: AppColors.surfaceAlt,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        )
                            : Text(
                          _otherName ?? 'Unknown user',
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.textPrimary,
                            fontFamily: 'Inter',
                          ),
                        ),
                        Text(
                          propertyTitle,
                          style: const TextStyle(
                            fontSize: 11,
                            color: AppColors.brand,
                            fontFamily: 'Inter',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ],
                    ),
                  ),
                  IconButton(
                    icon: const Icon(
                      Icons.phone_outlined,
                      color: AppColors.brand,
                      size: 20,
                    ),
                    onPressed: _callOtherParty,
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
      body: Column(
        children: [
          // Property context banner
          if (args is PropertyModel)
            GestureDetector(
              onTap: () => Navigator.pushNamed(
                context,
                AppRoutes.propertyDetail,
                arguments: args,
              ),
              child: Container(
                color: AppColors.brandLight,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 10,
                ),
                child: Row(
                  children: [
                    Container(
                      width: 36,
                      height: 36,
                      decoration: BoxDecoration(
                        color: AppColors.white,
                        borderRadius: BorderRadius.circular(8),
                      ),
                      child: const Icon(
                        Icons.home_outlined,
                        size: 18,
                        color: AppColors.brand,
                      ),
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            args.title,
                            style: const TextStyle(
                              fontSize: 12,
                              fontWeight: FontWeight.w600,
                              color: AppColors.brand,
                              fontFamily: 'Inter',
                            ),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            'KSh ${NumberFormat('#,##0').format(args.rent)}/mo - Tap to view',
                            style: const TextStyle(
                              fontSize: 11,
                              color: AppColors.textMuted,
                              fontFamily: 'Inter',
                            ),
                          ),
                        ],
                      ),
                    ),
                    const Icon(
                      Icons.arrow_forward_ios_rounded,
                      size: 12,
                      color: AppColors.brand,
                    ),
                  ],
                ),
              ),
            ),

          // Messages
          Expanded(
            child: _loading
                ? const Center(
              child: CircularProgressIndicator(color: AppColors.brand),
            )
                : _error != null || _chatId == null
                ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Text(
                  _error ?? 'Unable to load chat.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    color: AppColors.textMuted,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            )
                : StreamBuilder<List<MessageModel>>(
              stream: _chatId == null
                  ? const Stream.empty()
                  : _chatService.messagesStream(_chatId!),
              builder: (context, snap) {
                // Auto-scroll to bottom on new messages
                WidgetsBinding.instance.addPostFrameCallback((_) {
                  if (!_scrollCtrl.hasClients) return;
                  _scrollCtrl.animateTo(
                    _scrollCtrl.position.maxScrollExtent,
                    duration: const Duration(milliseconds: 250),
                    curve: Curves.easeOut,
                  );
                });

                if (snap.connectionState ==
                    ConnectionState.waiting) {
                  return const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.brand,
                    ),
                  );
                }

                final messages = snap.data ?? [];
                if (messages.isEmpty) {
                  return _emptyChat();
                }

                // Compute confirmation status directly in build.
                // No setState inside StreamBuilder builder!
                final alreadyConfirmed = messages.any(
                      (m) => m.type == MessageType.viewingConfirmed,
                );

                return ListView.builder(
                  controller: _scrollCtrl,
                  padding: const EdgeInsets.symmetric(
                    horizontal: 16,
                    vertical: 16,
                  ),
                  itemCount: messages.length,
                  itemBuilder: (_, i) {
                    final msg = messages[i];
                    final isMe = msg.senderId == _currentUserId;
                    final showDate = i == 0 ||
                        !_sameDay(
                          messages[i - 1].sentAt,
                          msg.sentAt,
                        );

                    return Column(
                      children: [
                        if (showDate) _dateSeparator(msg.sentAt),
                        _buildBubble(
                          msg: msg,
                          isMe: isMe,
                          alreadyConfirmed: alreadyConfirmed,
                        ),
                      ],
                    );
                  },
                );
              },
            ),
          ),

          // Input bar
          Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
            decoration: const BoxDecoration(
              color: AppColors.white,
              border: Border(
                top: BorderSide(color: AppColors.border, width: 0.5),
              ),
            ),
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.center,
              children: [
                IconButton(
                  icon: const Icon(
                    Icons.calendar_today_outlined,
                    size: 20,
                    color: AppColors.brand,
                  ),
                  tooltip: 'Schedule viewing',
                  onPressed: _showViewingPicker,
                  padding: EdgeInsets.zero,
                  constraints: const BoxConstraints(
                    minWidth: 40,
                    minHeight: 40,
                  ),
                ),
                Expanded(
                  child: Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius: BorderRadius.circular(AppRadius.pill),
                      border: Border.all(
                        color: AppColors.border,
                        width: 0.5,
                      ),
                    ),
                    child: Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Expanded(
                          child: TextField(
                            controller: _msgCtrl,
                            decoration: const InputDecoration(
                              hintText: 'Type a message...',
                              border: InputBorder.none,
                              enabledBorder: InputBorder.none,
                              focusedBorder: InputBorder.none,
                              contentPadding:
                              EdgeInsets.symmetric(vertical: 10),
                              isDense: true,
                            ),
                            maxLines: 4,
                            minLines: 1,
                            textInputAction: TextInputAction.send,
                            onSubmitted: (_) => _sendMessage(),
                          ),
                        ),
                        IconButton(
                          icon: const Icon(
                            Icons.attach_file_rounded,
                            size: 18,
                            color: AppColors.textMuted,
                          ),
                          onPressed: () {},
                          padding: EdgeInsets.zero,
                          constraints: const BoxConstraints(
                            minWidth: 36,
                            minHeight: 36,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                GestureDetector(
                  onTap: _sendMessage,
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: const BoxDecoration(
                      color: AppColors.brand,
                      shape: BoxShape.circle,
                    ),
                    child: const Icon(
                      Icons.send_rounded,
                      color: Colors.white,
                      size: 18,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // BUBBLE ROUTER
  // Routes each message to the correct widget based on type
  // and who is viewing (tenant vs landlord, sender vs receiver).
  // alreadyConfirmed is computed once per build from the message list.
  // ---------------------------------------------------------

  Widget _buildBubble({
    required MessageModel msg,
    required bool isMe,
    required bool alreadyConfirmed,
  }) {
    switch (msg.type) {
      case MessageType.viewingRequest:
      // Landlord sees the card + Confirm button (disabled once confirmed)
        if (_isLandlord && !isMe) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _viewingCard(msg),
              const SizedBox(height: 4),
              if (!alreadyConfirmed)
                _ConfirmViewingButton(
                  chatId: _chatId!,
                  currentUserId: _currentUserId,
                  tenantId: _tenantId!,
                  viewingDate: msg.viewingDate,
                  onConfirmed: () {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text(
                            'Viewing confirmed! Tenant has been notified.'),
                        backgroundColor: AppColors.success,
                      ),
                    );
                  },
                  onError: (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(content: Text(e)),
                    );
                  },
                )
              else
                _alreadyConfirmedBadge(),
            ],
          );
        }
        // Tenant sees the card + Cancel / Reschedule buttons
        // only on their own pending request (not confirmed ones).
        if (!_isLandlord && isMe && !alreadyConfirmed) {
          return Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              _viewingCard(msg),
              const SizedBox(height: 4),
              _tenantViewingActions(msg),
            ],
          );
        }
        return _viewingCard(msg);

      case MessageType.viewingConfirmed:
        return _viewingCard(msg);

      case MessageType.viewingCancelled:
        return _viewingCard(msg);

      case MessageType.viewingRescheduled:
        return _viewingCard(msg);

      default:
      // Plain text / image bubble
        return _buildTextBubble(msg, isMe);
    }
  }

  // ---------------------------------------------------------
  // TEXT / IMAGE BUBBLE
  // ---------------------------------------------------------

  Widget _buildTextBubble(MessageModel msg, bool isMe) {
    return Align(
      alignment: isMe ? Alignment.centerRight : Alignment.centerLeft,
      child: Column(
        crossAxisAlignment:
        isMe ? CrossAxisAlignment.end : CrossAxisAlignment.start,
        children: [
          Container(
            constraints: BoxConstraints(
              maxWidth: MediaQuery.of(context).size.width * 0.72,
            ),
            margin: const EdgeInsets.only(bottom: 2),
            padding: const EdgeInsets.symmetric(
              horizontal: 14,
              vertical: 10,
            ),
            decoration: BoxDecoration(
              color: isMe ? AppColors.brand : AppColors.white,
              borderRadius: BorderRadius.only(
                topLeft: const Radius.circular(16),
                topRight: const Radius.circular(16),
                bottomLeft: Radius.circular(isMe ? 16 : 4),
                bottomRight: Radius.circular(isMe ? 4 : 16),
              ),
              border: isMe
                  ? null
                  : Border.all(color: AppColors.border, width: 0.5),
            ),
            child: Text(
              msg.text,
              style: TextStyle(
                fontSize: 14,
                color: isMe ? Colors.white : AppColors.textPrimary,
                fontFamily: 'Inter',
                height: 1.4,
              ),
            ),
          ),
          Padding(
            padding:
            const EdgeInsets.only(bottom: 12, left: 4, right: 4),
            child: Text(
              DateFormat('h:mm a').format(msg.sentAt),
              style: const TextStyle(
                fontSize: 10,
                color: AppColors.textMuted,
                fontFamily: 'Inter',
              ),
            ),
          ),
        ],
      ),
    );
  }

  // ---------------------------------------------------------
  // VIEWING CARD
  // Renders a system-style card for all viewing message types.
  // ---------------------------------------------------------

  Widget _viewingCard(MessageModel msg) {
    late Color bg;
    late Color border;
    late Color iconColor;
    late IconData icon;
    late String title;

    switch (msg.type) {
      case MessageType.viewingConfirmed:
        bg = AppColors.successLight;
        border = const Color(0xFF9FE1CB);
        iconColor = AppColors.success;
        icon = Icons.check_circle_outline_rounded;
        title = 'Viewing confirmed';
        break;
      case MessageType.viewingCancelled:
        bg = AppColors.dangerLight;
        border = const Color(0xFFFFB3B3);
        iconColor = AppColors.danger;
        icon = Icons.cancel_outlined;
        title = 'Viewing cancelled';
        break;
      case MessageType.viewingRescheduled:
        bg = AppColors.infoLight;
        border = const Color(0xFFB3D9FF);
        iconColor = AppColors.info;
        icon = Icons.update_rounded;
        title = 'Viewing rescheduled';
        break;
      default: // viewingRequest
        bg = AppColors.accentLight;
        border = const Color(0xFFF5C77E);
        iconColor = AppColors.accent;
        icon = Icons.calendar_today_outlined;
        title = 'Viewing requested';
    }

    return Align(
      alignment: Alignment.center,
      child: Container(
        margin: const EdgeInsets.symmetric(vertical: 8),
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        constraints: const BoxConstraints(maxWidth: 320),
        decoration: BoxDecoration(
          color: bg,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: border),
        ),
        child: Row(
          children: [
            Icon(icon, size: 20, color: iconColor),
            const SizedBox(width: 10),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    title,
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                      color: iconColor,
                      fontFamily: 'Inter',
                    ),
                  ),
                  if (msg.viewingDate != null &&
                      msg.type != MessageType.viewingCancelled &&
                      msg.type != MessageType.viewingRescheduled)
                    Text(
                      DateFormat('EEE d MMM - h:mm a')
                          .format(msg.viewingDate!),
                      style: const TextStyle(
                        fontSize: 12,
                        color: AppColors.textMuted,
                        fontFamily: 'Inter',
                      ),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // ALREADY CONFIRMED BADGE
  // ---------------------------------------------------------

  Widget _alreadyConfirmedBadge() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.center,
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          decoration: BoxDecoration(
            color: AppColors.successLight,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: const Color(0xFF9FE1CB)),
          ),
          child: const Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(Icons.check_circle_rounded,
                  size: 14, color: AppColors.success),
              SizedBox(width: 6),
              Flexible(
                child: Text(
                  'Already confirmed',
                  style: TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.success,
                    fontFamily: 'Inter',
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // TENANT - CANCEL + RESCHEDULE BUTTONS
  // ---------------------------------------------------------

  Widget _tenantViewingActions(MessageModel msg) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10, top: 2),
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 8,
        runSpacing: 6,
        children: [
          // Cancel button — subtle, outlined
          _ActionChip(
            label: 'Cancel',
            icon: Icons.close_rounded,
            foregroundColor: AppColors.danger,
            backgroundColor: AppColors.dangerLight,
            borderColor: AppColors.danger.withOpacity(0.25),
            onTap: _handleCancelViewing,
          ),
          // Reschedule button — filled, prominent
          _ActionChip(
            label: 'Reschedule',
            icon: Icons.edit_calendar_rounded,
            foregroundColor: Colors.white,
            backgroundColor: AppColors.info,
            borderColor: Colors.transparent,
            onTap: _handleRescheduleViewing,
          ),
        ],
      ),
    );
  }

  Future<void> _handleCancelViewing() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(AppRadius.lg)),
        title: const Text('Cancel viewing?'),
        content: const Text(
            'This will notify the landlord that you have cancelled '
                'your viewing request.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Keep it'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Yes, cancel',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );

    if (confirm != true || _chatId == null) return;

    try {
      await _chatService.cancelViewing(
        chatId: _chatId!,
        senderId: _currentUserId,
        landlordId: _landlordId!,
      );
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Viewing request cancelled.')),
      );
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(e.toString())));
    }
  }

  Future<void> _handleRescheduleViewing() async {
    if (_chatId == null) return;

    DateTime selectedDate = DateTime.now().add(const Duration(days: 1));
    TimeOfDay selectedTime = const TimeOfDay(hour: 10, minute: 0);

    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => StatefulBuilder(
        builder: (ctx, setB) => Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: AppColors.white,
            borderRadius:
            BorderRadius.vertical(top: Radius.circular(20)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Reschedule viewing', style: AppText.h3),
              const SizedBox(height: 6),
              const Text(
                'Choose a new date and time. The landlord will be notified.',
                style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter'),
              ),
              const SizedBox(height: 16),
              CalendarDatePicker(
                initialDate: selectedDate,
                firstDate: DateTime.now(),
                lastDate: DateTime.now().add(const Duration(days: 60)),
                onDateChanged: (d) => setB(() => selectedDate = d),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  const Icon(Icons.access_time_rounded,
                      size: 18, color: AppColors.brand),
                  const SizedBox(width: 8),
                  const Text('Time',
                      style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          fontFamily: 'Inter')),
                  const Spacer(),
                  GestureDetector(
                    onTap: () async {
                      final picked = await showTimePicker(
                        context: ctx,
                        initialTime: selectedTime,
                      );
                      if (picked != null) {
                        setB(() => selectedTime = picked);
                      }
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(
                          horizontal: 16, vertical: 10),
                      decoration: BoxDecoration(
                        color: AppColors.surfaceAlt,
                        borderRadius:
                        BorderRadius.circular(AppRadius.md),
                        border: Border.all(color: AppColors.border),
                      ),
                      child: Text(
                        selectedTime.format(ctx),
                        style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            color: AppColors.brand,
                            fontFamily: 'Inter'),
                      ),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              ElevatedButton(
                onPressed: () async {
                  final newDate = DateTime(
                    selectedDate.year,
                    selectedDate.month,
                    selectedDate.day,
                    selectedTime.hour,
                    selectedTime.minute,
                  );
                  Navigator.pop(ctx);
                  try {
                    await _chatService.rescheduleViewing(
                      chatId: _chatId!,
                      senderId: _currentUserId,
                      newDate: newDate,
                      landlordId: _landlordId!,
                    );
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                          content: Text(
                              'Viewing rescheduled. Landlord notified.'),
                          backgroundColor: AppColors.info),
                    );
                  } catch (e) {
                    if (!mounted) return;
                    ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(content: Text(e.toString())));
                  }
                },
                child: const Text('Send new request'),
              ),
              const SizedBox(height: 16),
            ],
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // DATE SEPARATOR
  // ---------------------------------------------------------

  Widget _dateSeparator(DateTime date) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Center(
        child: Container(
          padding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 5,
          ),
          decoration: BoxDecoration(
            color: AppColors.surfaceAlt,
            borderRadius: BorderRadius.circular(AppRadius.pill),
          ),
          child: Text(
            _formatDate(date),
            style: const TextStyle(
              fontSize: 11,
              color: AppColors.textMuted,
              fontWeight: FontWeight.w500,
              fontFamily: 'Inter',
            ),
          ),
        ),
      ),
    );
  }

  // ---------------------------------------------------------
  // EMPTY CHAT
  // ---------------------------------------------------------

  Widget _emptyChat() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 72,
            height: 72,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(
              Icons.chat_bubble_outline_rounded,
              size: 32,
              color: AppColors.brand,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Start the conversation',
            style: AppText.h4,
          ),
          const SizedBox(height: 6),
          const Text(
            'Say hello or ask about availability.',
            style: TextStyle(
              fontSize: 13,
              color: AppColors.textMuted,
              fontFamily: 'Inter',
            ),
          ),
          const SizedBox(height: 20),
          Wrap(
            spacing: 8,
            children: [
              _quickMsg('Is it still available?'),
              _quickMsg('Can I view it this weekend?'),
              _quickMsg("What's the deposit?"),
            ],
          ),
        ],
      ),
    );
  }

  Widget _quickMsg(String text) {
    return GestureDetector(
      onTap: () {
        _msgCtrl.text = text;
        _sendMessage();
      },
      child: Container(
        margin: const EdgeInsets.only(bottom: 8),
        padding: const EdgeInsets.symmetric(
          horizontal: 14,
          vertical: 9,
        ),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.pill),
          border: Border.all(color: AppColors.brand),
        ),
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w500,
            color: AppColors.brand,
            fontFamily: 'Inter',
          ),
        ),
      ),
    );
  }

  bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  String _formatDate(DateTime d) {
    final now = DateTime.now();
    if (_sameDay(d, now)) return 'Today';
    if (_sameDay(d, now.subtract(const Duration(days: 1)))) return 'Yesterday';
    return DateFormat('EEE, d MMM').format(d);
  }
}

// =============================================================
// CONFIRM VIEWING BUTTON - extracted StatefulWidget
// Prevents accidental double-taps and rebuild issues.
// =============================================================

class _ConfirmViewingButton extends StatefulWidget {
  final String chatId;
  final String currentUserId;
  final String tenantId;
  final DateTime? viewingDate;
  final VoidCallback onConfirmed;
  final ValueChanged<String> onError;

  const _ConfirmViewingButton({
    required this.chatId,
    required this.currentUserId,
    required this.tenantId,
    required this.viewingDate,
    required this.onConfirmed,
    required this.onError,
  });

  @override
  State<_ConfirmViewingButton> createState() => _ConfirmViewingButtonState();
}

class _ConfirmViewingButtonState extends State<_ConfirmViewingButton> {
  bool _isConfirming = false;

  Future<void> _handleConfirm() async {
    if (_isConfirming || widget.viewingDate == null) return;

    setState(() => _isConfirming = true);

    try {
      await ChatService().confirmViewing(
        chatId: widget.chatId,
        senderId: widget.currentUserId,
        viewingDate: widget.viewingDate!,
        tenantId: widget.tenantId,
      );
      widget.onConfirmed();
    } catch (e) {
      widget.onError(e.toString());
    } finally {
      if (mounted) {
        setState(() => _isConfirming = false);
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Align(
        alignment: Alignment.center,
        child: ElevatedButton.icon(
          onPressed: _isConfirming || widget.viewingDate == null
              ? null
              : _handleConfirm,
          icon: _isConfirming
              ? const SizedBox(
            width: 18,
            height: 18,
            child: CircularProgressIndicator(
              strokeWidth: 2,
              color: Colors.white,
            ),
          )
              : const Icon(Icons.check_circle_outline, size: 18),
          label: Text(_isConfirming ? 'Confirming...' : 'Confirm Viewing'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.success,
            foregroundColor: Colors.white,
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(AppRadius.pill),
            ),
          ),
        ),
      ),
    );
  }
}

// =============================================================
// ACTION CHIP — compact, professional action button
// =============================================================

class _ActionChip extends StatelessWidget {
  final String label;
  final IconData icon;
  final Color foregroundColor;
  final Color backgroundColor;
  final Color borderColor;
  final VoidCallback onTap;

  const _ActionChip({
    required this.label,
    required this.icon,
    required this.foregroundColor,
    required this.backgroundColor,
    required this.borderColor,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        splashColor: foregroundColor.withOpacity(0.08),
        highlightColor: foregroundColor.withOpacity(0.04),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7),
          decoration: BoxDecoration(
            color: backgroundColor,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(color: borderColor, width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 14,
                color: foregroundColor,
              ),
              const SizedBox(width: 6),
              Text(
                label,
                style: TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: foregroundColor,
                  fontFamily: 'Inter',
                  letterSpacing: 0.2,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

