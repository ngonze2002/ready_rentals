import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import 'package:flutter/foundation.dart';

import '../../models/chat_model.dart';
import '../../models/property_model.dart';
import '../../models/user_model.dart';
import '../constants/app_constants.dart';

class ChatService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  CollectionReference<Map<String, dynamic>> get _chats =>
      _db.collection(AppStrings.chatsCollection);

  //==========================================================
  // CREATE OR RETURN EXISTING CHAT
  //==========================================================

  Future<String> getOrCreateChat({
    required UserModel tenant,
    required UserModel landlord,
    required PropertyModel property,
  }) async {
    final ids = [tenant.uid, landlord.uid]..sort();
    final chatId = "${ids[0]}_${ids[1]}_${property.id}";
    final ref = _chats.doc(chatId);
    final snapshot = await ref.get();

    if (snapshot.exists) {
      return chatId;
    }

    final chat = ChatModel(
      id: chatId,
      tenantId: tenant.uid,
      tenantName: tenant.fullName,
      tenantPhoto: tenant.photoUrl,
      landlordId: landlord.uid,
      landlordName: landlord.fullName,
      landlordPhoto: landlord.photoUrl,
      propertyId: property.id,
      propertyTitle: property.title,
      propertyRent: property.rent,
      participants: [tenant.uid, landlord.uid],
      lastMessage: '',
      lastMessageAt: DateTime.now(),
      unreadCounts: {tenant.uid: 0, landlord.uid: 0},
      isViewingScheduled: false,
      viewingDate: null,
    );

    final data = chat.toMap();
    data["unreadCounts"] = {
      tenant.uid: 0,
      landlord.uid: 0,
    };

    await ref.set(data);
    return chatId;
  }

  //==========================================================
  // GET CHAT BY ID
  //==========================================================

  Future<ChatModel?> getChat(String chatId) async {
    final doc = await _chats.doc(chatId).get();
    if (!doc.exists) return null;
    return ChatModel.fromMap(doc.data()!, doc.id);
  }

  //==========================================================
  // DELETE CHAT
  //==========================================================

  Future<void> deleteChat(String chatId) async {
    final messages = await _chats
        .doc(chatId)
        .collection(AppStrings.messagesCollection)
        .get();

    final batch = _db.batch();
    for (final doc in messages.docs) {
      batch.delete(doc.reference);
    }
    batch.delete(_chats.doc(chatId));
    await batch.commit();
  }

  //==========================================================
  // USER CHATS
  //==========================================================

  Stream<List<ChatModel>> userChats(String userId) {
    return _chats
        .where('participants', arrayContains: userId)
        .orderBy('lastMessageAt', descending: true)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map((doc) => ChatModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }

  //==========================================================
  // SINGLE CHAT STREAM
  //==========================================================

  Stream<ChatModel?> chatStream(String chatId) {
    return _chats.doc(chatId).snapshots().map(
          (doc) => doc.exists ? ChatModel.fromMap(doc.data()!, doc.id) : null,
    );
  }

  //==========================================================
  // MESSAGE STREAM
  //==========================================================

  Stream<List<MessageModel>> messagesStream(String chatId) {
    return _chats
        .doc(chatId)
        .collection(AppStrings.messagesCollection)
        .orderBy('sentAt', descending: false)
        .snapshots()
        .map(
          (snapshot) => snapshot.docs
          .map((doc) => MessageModel.fromMap(doc.data(), doc.id))
          .toList(),
    );
  }

  //==========================================================
  // LAST MESSAGE
  //==========================================================

  Future<MessageModel?> getLastMessage(String chatId) async {
    final snap = await _chats
        .doc(chatId)
        .collection(AppStrings.messagesCollection)
        .orderBy('sentAt', descending: true)
        .limit(1)
        .get();

    if (snap.docs.isEmpty) return null;
    return MessageModel.fromMap(snap.docs.first.data(), snap.docs.first.id);
  }

  //==========================================================
  // MARK CHAT READ
  //==========================================================

  Future<void> markRead({
    required String chatId,
    required String currentUserId,
  }) async {
    await _chats.doc(chatId).update({
      "unreadCounts.$currentUserId": 0,
    });
  }

  //==========================================================
  // TOTAL UNREAD
  //==========================================================

  Stream<int> unreadCountStream(String userId) {
    return _chats
        .where("participants", arrayContains: userId)
        .snapshots()
        .map((snapshot) {
      int total = 0;
      for (final doc in snapshot.docs) {
        final unread = Map<String, dynamic>.from(
          doc.data()["unreadCounts"] ?? {},
        );
        total += (unread[userId] as num?)?.toInt() ?? 0;
      }
      return total;
    });
  }

  //==========================================================
  // SEND MESSAGE
  //==========================================================

  Future<void> sendMessage({
    required String chatId,
    required String senderId,
    required String text,
    MessageType type = MessageType.text,
    String? imageUrl,
    DateTime? viewingDate,
  }) async {
    final chatRef = _chats.doc(chatId);

    await _db.runTransaction((transaction) async {
      final chatSnap = await transaction.get(chatRef);

      if (!chatSnap.exists) {
        throw Exception("Chat does not exist.");
      }

      final data = chatSnap.data()!;
      final participants = List<String>.from(data["participants"] ?? []);

      if (!participants.contains(senderId)) {
        throw Exception("Sender is not part of this chat.");
      }

      final receiverId = participants.firstWhere((id) => id != senderId);
      final msgId = _uuid.v4();

      final message = MessageModel(
        id: msgId,
        chatId: chatId,
        senderId: senderId,
        text: text,
        sentAt: DateTime.now(),
        type: type,
        imageUrl: imageUrl,
        viewingDate: viewingDate,
      );

      transaction.set(
        chatRef.collection(AppStrings.messagesCollection).doc(msgId),
        message.toMap(),
      );

      final unread = Map<String, dynamic>.from(data["unreadCounts"] ?? {});
      unread[receiverId] = (unread[receiverId] ?? 0) + 1;
      unread.putIfAbsent(senderId, () => 0);

      transaction.update(chatRef, {
        "lastMessage": text,
        "lastMessageAt": FieldValue.serverTimestamp(),
        "unreadCounts": unread,
      });
    });
  }

  //==========================================================
  // SEND IMAGE MESSAGE
  //==========================================================

  Future<void> sendImage({
    required String chatId,
    required String senderId,
    required String imageUrl,
  }) async {
    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: '📷 Photo',
      type: MessageType.image,
      imageUrl: imageUrl,
    );
  }

  //==========================================================
  // VIEWING REQUEST
  //==========================================================

  Future<void> scheduleViewing({
    required String chatId,
    required String senderId,
    required DateTime viewingDate,
  }) async {
    final formatted = _formatDate(viewingDate);

    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: 'Viewing requested for $formatted',
      type: MessageType.viewingRequest,
      viewingDate: viewingDate,
    );

    await _chats.doc(chatId).update({
      'isViewingScheduled': true,
      'viewingDate': Timestamp.fromDate(viewingDate),
    });
  }

  //==========================================================
  // CONFIRM VIEWING
  // Wrapped in a transaction to prevent race conditions.
  // Guard: throws if a viewingConfirmed message already exists.
  //==========================================================

  Future<void> confirmViewing({
    required String chatId,
    required String senderId,
    required DateTime viewingDate,
    required String tenantId,
  }) async {
    final formatted = _formatDate(viewingDate);

    await _db.runTransaction((transaction) async {
      final chatRef = _chats.doc(chatId);
      final chatSnap = await transaction.get(chatRef);

      if (!chatSnap.exists) {
        throw Exception("Chat does not exist.");
      }

      // Guard inside transaction: check for existing confirmation
      final existingQuery = await _chats
          .doc(chatId)
          .collection(AppStrings.messagesCollection)
          .where('type', isEqualTo: MessageType.viewingConfirmed.name)
          .limit(1)
          .get();

      if (existingQuery.docs.isNotEmpty) {
        throw Exception(
          'This viewing has already been confirmed. '
              'Ask the tenant to send a new request if the time needs to change.',
        );
      }

      final msgId = _uuid.v4();
      final message = MessageModel(
        id: msgId,
        chatId: chatId,
        senderId: senderId,
        text: 'Viewing confirmed for $formatted',
        sentAt: DateTime.now(),
        type: MessageType.viewingConfirmed,
        viewingDate: viewingDate,
      );

      transaction.set(
        chatRef.collection(AppStrings.messagesCollection).doc(msgId),
        message.toMap(),
      );

      transaction.update(chatRef, {
        'isViewingScheduled': true,
        'viewingDate': Timestamp.fromDate(viewingDate),
      });
    });

    await _sendNotification(
      userId: tenantId,
      title: 'Viewing Confirmed ✅',
      body: 'Your landlord confirmed the viewing for $formatted',
      data: {'chatId': chatId, 'type': 'viewing_confirmed'},
    );
  }

  //==========================================================
  // CANCEL VIEWING
  // Called by tenant. Marks chat as no longer scheduled
  // and sends a system card message.
  //==========================================================

  Future<void> cancelViewing({
    required String chatId,
    required String senderId,
    required String landlordId,
  }) async {
    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: 'Viewing request cancelled',
      type: MessageType.viewingCancelled,
    );

    await _chats.doc(chatId).update({
      'isViewingScheduled': false,
      'viewingDate': null,
    });

    await _sendNotification(
      userId: landlordId,
      title: 'Viewing Cancelled',
      body: 'The tenant has cancelled their viewing request.',
      data: {'chatId': chatId, 'type': 'viewing_cancelled'},
    );
  }

  //==========================================================
  // RESCHEDULE VIEWING
  // Called by tenant. Cancels old request and sends a new one.
  //==========================================================

  Future<void> rescheduleViewing({
    required String chatId,
    required String senderId,
    required DateTime newDate,
    required String landlordId,
  }) async {
    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: 'Viewing request rescheduled',
      type: MessageType.viewingRescheduled,
    );

    final formatted = _formatDate(newDate);

    await sendMessage(
      chatId: chatId,
      senderId: senderId,
      text: 'New viewing requested for $formatted',
      type: MessageType.viewingRequest,
      viewingDate: newDate,
    );

    await _chats.doc(chatId).update({
      'isViewingScheduled': true,
      'viewingDate': Timestamp.fromDate(newDate),
    });

    await _sendNotification(
      userId: landlordId,
      title: 'Viewing Rescheduled',
      body: 'The tenant has requested a new viewing for $formatted',
      data: {'chatId': chatId, 'type': 'viewing_rescheduled'},
    );
  }

  //==========================================================
  // PUSH NOTIFICATION
  //==========================================================

  Future<void> _sendNotification({
    required String userId,
    required String title,
    required String body,
    Map<String, String>? data,
  }) async {
    try {
      await FirebaseFirestore.instance.collection('notifications').add({
        'userId': userId,
        'title': title,
        'body': body,
        'data': data,
        'read': false,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      debugPrint('Notification error: $e');
    }
  }

  //==========================================================
  // DELETE MESSAGE
  //==========================================================

  Future<void> deleteMessage({
    required String chatId,
    required String messageId,
  }) async {
    await _chats
        .doc(chatId)
        .collection(AppStrings.messagesCollection)
        .doc(messageId)
        .delete();
  }

  //==========================================================
  // DATE FORMATTER
  //==========================================================

  String _formatDate(DateTime date) {
    const months = [
      'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
      'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
    ];
    return '${date.day} ${months[date.month - 1]} ${date.year} '
        '${date.hour.toString().padLeft(2, '0')}:'
        '${date.minute.toString().padLeft(2, '0')}';
  }
}