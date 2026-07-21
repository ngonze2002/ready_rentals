import 'package:cloud_firestore/cloud_firestore.dart';

/// Message types supported in chat
enum MessageType {
  text,
  image,
  viewingRequest,
  viewingConfirmed,
  viewingCancelled,
  viewingRescheduled,
}

//==========================================================
// CHAT MODEL
//==========================================================

class ChatModel {
  final String id;
  final String tenantId;
  final String tenantName;
  final String? tenantPhoto;
  final String landlordId;
  final String landlordName;
  final String? landlordPhoto;
  final String propertyId;
  final String propertyTitle;
  final double propertyRent;
  final List<String> participants;
  final String lastMessage;
  final DateTime lastMessageAt;
  final Map<String, int> unreadCounts;
  final bool isViewingScheduled;
  final DateTime? viewingDate;

  ChatModel({
    required this.id,
    required this.tenantId,
    required this.tenantName,
    this.tenantPhoto,
    required this.landlordId,
    required this.landlordName,
    this.landlordPhoto,
    required this.propertyId,
    required this.propertyTitle,
    required this.propertyRent,
    required this.participants,
    required this.lastMessage,
    required this.lastMessageAt,
    required this.unreadCounts,
    required this.isViewingScheduled,
    this.viewingDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'tenantId': tenantId,
      'tenantName': tenantName,
      'tenantPhoto': tenantPhoto,
      'landlordId': landlordId,
      'landlordName': landlordName,
      'landlordPhoto': landlordPhoto,
      'propertyId': propertyId,
      'propertyTitle': propertyTitle,
      'propertyRent': propertyRent,
      'participants': participants,
      'lastMessage': lastMessage,
      'lastMessageAt': Timestamp.fromDate(lastMessageAt),
      'unreadCounts': unreadCounts,
      'isViewingScheduled': isViewingScheduled,
      'viewingDate': viewingDate != null ? Timestamp.fromDate(viewingDate!) : null,
    };
  }

  factory ChatModel.fromMap(Map<String, dynamic> map, String documentId) {
    return ChatModel(
      id: documentId,
      tenantId: map['tenantId'] ?? '',
      tenantName: map['tenantName'] ?? '',
      tenantPhoto: map['tenantPhoto'],
      landlordId: map['landlordId'] ?? '',
      landlordName: map['landlordName'] ?? '',
      landlordPhoto: map['landlordPhoto'],
      propertyId: map['propertyId'] ?? '',
      propertyTitle: map['propertyTitle'] ?? '',
      propertyRent: (map['propertyRent'] as num?)?.toDouble() ?? 0.0,
      participants: List<String>.from(map['participants'] ?? []),
      lastMessage: map['lastMessage'] ?? '',
      lastMessageAt: (map['lastMessageAt'] as Timestamp).toDate(),
      unreadCounts: Map<String, int>.from(
        (map['unreadCounts'] as Map<String, dynamic>?)?.map(
              (k, v) => MapEntry(k, (v as num).toInt()),
        ) ??
            {},
      ),
      isViewingScheduled: map['isViewingScheduled'] ?? false,
      viewingDate: map['viewingDate'] != null
          ? (map['viewingDate'] as Timestamp).toDate()
          : null,
    );
  }
}

//==========================================================
// MESSAGE MODEL
//==========================================================

class MessageModel {
  final String id;
  final String chatId;
  final String senderId;
  final String text;
  final DateTime sentAt;
  final MessageType type;
  final String? imageUrl;
  final DateTime? viewingDate;

  MessageModel({
    required this.id,
    required this.chatId,
    required this.senderId,
    required this.text,
    required this.sentAt,
    required this.type,
    this.imageUrl,
    this.viewingDate,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'chatId': chatId,
      'senderId': senderId,
      'text': text,
      'sentAt': Timestamp.fromDate(sentAt),
      'type': type.name,
      'imageUrl': imageUrl,
      'viewingDate': viewingDate != null ? Timestamp.fromDate(viewingDate!) : null,
    };
  }

  factory MessageModel.fromMap(Map<String, dynamic> map, String documentId) {
    return MessageModel(
      id: documentId,
      chatId: map['chatId'] ?? '',
      senderId: map['senderId'] ?? '',
      text: map['text'] ?? '',
      sentAt: (map['sentAt'] as Timestamp).toDate(),
      type: MessageType.values.byName(map['type'] ?? 'text'),
      imageUrl: map['imageUrl'],
      viewingDate: map['viewingDate'] != null
          ? (map['viewingDate'] as Timestamp).toDate()
          : null,
    );
  }
}