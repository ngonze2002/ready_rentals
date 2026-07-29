import 'package:cloud_firestore/cloud_firestore.dart';

enum TransactionStatus {
  pending,    // STK push sent, waiting for user PIN
  processing, // PIN entered, waiting for Safaricom confirmation
  completed,  // Payment confirmed by Daraja callback
  failed,     // Payment failed or cancelled
  timedOut,   // No response within 2 minutes
}

enum TransactionType {
  boostBronze,  // 7-day boost — KSh 500
  boostSilver,  // 14-day boost — KSh 800
  boostGold,    // 30-day boost — KSh 1200
  verificationFee, // Paid verification service
}

class MpesaTransaction {
  final String id;
  final String userId;
  final String? propertyId;
  final TransactionType type;
  final TransactionStatus status;
  final double amount;
  final String phoneNumber;
  final String merchantRequestId;
  final String checkoutRequestId;
  final String? mpesaReceiptNumber;   // Set on success
  final String? resultDesc;           // Human-readable result from Safaricom
  final int? resultCode;              // 0 = success
  final DateTime createdAt;
  final DateTime? completedAt;

  MpesaTransaction({
    required this.id,
    required this.userId,
    this.propertyId,
    required this.type,
    required this.status,
    required this.amount,
    required this.phoneNumber,
    required this.merchantRequestId,
    required this.checkoutRequestId,
    this.mpesaReceiptNumber,
    this.resultDesc,
    this.resultCode,
    required this.createdAt,
    this.completedAt,
  });

  bool get isSuccess   => status == TransactionStatus.completed;
  bool get isPending   => status == TransactionStatus.pending ||
      status == TransactionStatus.processing;
  bool get isFailed    => status == TransactionStatus.failed ||
      status == TransactionStatus.timedOut;

  String get typeLabel {
    switch (type) {
      case TransactionType.boostBronze: return 'Bronze Boost — 7 days';
      case TransactionType.boostSilver: return 'Silver Boost — 14 days';
      case TransactionType.boostGold:   return 'Gold Boost — 30 days';
      case TransactionType.verificationFee: return 'Verification fee';
    }
  }

  int get boostDays {
    switch (type) {
      case TransactionType.boostBronze: return 7;
      case TransactionType.boostSilver: return 14;
      case TransactionType.boostGold:   return 30;
      default: return 0;
    }
  }

  factory MpesaTransaction.fromMap(Map<String, dynamic> map, String id) {
    return MpesaTransaction(
      id:                  id,
      userId:              map['userId'] ?? '',
      propertyId:          map['propertyId'],
      type:                TransactionType.values.firstWhere(
            (t) => t.name == (map['type'] ?? 'boostBronze'),
        orElse: () => TransactionType.boostBronze,
      ),
      status:              TransactionStatus.values.firstWhere(
            (s) => s.name == (map['status'] ?? 'pending'),
        orElse: () => TransactionStatus.pending,
      ),
      amount:              (map['amount'] ?? 0).toDouble(),
      phoneNumber:         map['phoneNumber'] ?? '',
      merchantRequestId:   map['merchantRequestId'] ?? '',
      checkoutRequestId:   map['checkoutRequestId'] ?? '',
      mpesaReceiptNumber:  map['mpesaReceiptNumber'],
      resultDesc:          map['resultDesc'],
      resultCode:          map['resultCode'],
      createdAt:           (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      completedAt:         (map['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  Map<String, dynamic> toMap() => {
    'userId':               userId,
    'propertyId':           propertyId,
    'type':                 type.name,
    'status':               status.name,
    'amount':               amount,
    'phoneNumber':          phoneNumber,
    'merchantRequestId':    merchantRequestId,
    'checkoutRequestId':    checkoutRequestId,
    'mpesaReceiptNumber':   mpesaReceiptNumber,
    'resultDesc':           resultDesc,
    'resultCode':           resultCode,
    'createdAt':            Timestamp.fromDate(createdAt),
    'completedAt':          completedAt != null
        ? Timestamp.fromDate(completedAt!)
        : null,
  };

  MpesaTransaction copyWith({
    TransactionStatus? status,
    String? mpesaReceiptNumber,
    String? resultDesc,
    int? resultCode,
    DateTime? completedAt,
  }) => MpesaTransaction(
    id:                  id,
    userId:              userId,
    propertyId:          propertyId,
    type:                type,
    status:              status ?? this.status,
    amount:              amount,
    phoneNumber:         phoneNumber,
    merchantRequestId:   merchantRequestId,
    checkoutRequestId:   checkoutRequestId,
    mpesaReceiptNumber:  mpesaReceiptNumber ?? this.mpesaReceiptNumber,
    resultDesc:          resultDesc ?? this.resultDesc,
    resultCode:          resultCode ?? this.resultCode,
    createdAt:           createdAt,
    completedAt:         completedAt ?? this.completedAt,
  );
}

// ── Boost packages ─────────────────────────────────────────
class BoostPackage {
  final String id;
  final TransactionType type;
  final String name;
  final int days;
  final double amount;
  final String emoji;
  final String badge;
  final int visibilityMultiplier;
  final bool enabled;
  final int order;
  final List<String> features;

  const BoostPackage({
    required this.id,
    required this.type,
    required this.name,
    required this.days,
    required this.amount,
    required this.emoji,
    required this.badge,
    required this.visibilityMultiplier,
    required this.enabled,
    required this.order,
    required this.features,
  });

  factory BoostPackage.fromFirestore(
      DocumentSnapshot<Map<String, dynamic>> doc) {
    final data = doc.data()!;

    return BoostPackage(
      id: doc.id,
      type: TransactionType.values.firstWhere(
            (t) => t.name == data['type'],
        orElse: () => TransactionType.boostBronze,
      ),
      name: data['name'] ?? '',
      days: (data['days'] as num).toInt(),
      amount: (data['price'] as num).toDouble(),
      emoji: data['emoji'] ?? '',
      badge: data['badge'] ?? '',
      visibilityMultiplier:
      (data['visibilityMultiplier'] as num?)?.toInt() ?? 1,
      enabled: data['enabled'] ?? true,
      order: (data['order'] as num?)?.toInt() ?? 0,
      features: List<String>.from(data['features'] ?? const []),
    );
  }
}