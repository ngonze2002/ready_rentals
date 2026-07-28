import 'dart:async';
import 'dart:convert';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../../models/mpesa_transaction.dart';

class MpesaService {
  final FirebaseFirestore _db = FirebaseFirestore.instance;

  // ── Backend URL ────────────────────────────────────────────
  // Must match your Vercel deployment URL exactly (no trailing slash).
  static const String _backendUrl =
  String.fromEnvironment('MPESA_BACKEND_URL',
      defaultValue: 'https://readyrentals-admin-3blx.vercel.app');

  static const String _txCollection = 'mpesa_transactions';

  // ── Initiate STK Push ──────────────────────────────────────
  Future<MpesaTransaction> initiateBoost({
    required String userId,
    required String propertyId,
    required BoostPackage package,
    required String phoneNumber,
  }) async {
    final phone = _normalisePhone(phoneNumber);

    debugPrint('[MpesaService] POST $_backendUrl/api/mpesa/stk  phone=$phone type=${package.type.name}');

    http.Response response;
    try {
      response = await http
          .post(
        Uri.parse('$_backendUrl/api/mpesa/stk'),
        headers: {
          'Content-Type': 'application/json',
          'Accept':       'application/json',
        },
        body: jsonEncode({
          'userId':      userId,
          'propertyId':  propertyId,
          'type':        package.type.name,
          'amount':      package.amount.toInt(),
          'phone':       phone,
          'description': 'ReadyRentals ${package.name} Boost',
        }),
      )
          .timeout(const Duration(seconds: 30));
    } on Exception catch (e) {
      // Network-level failure (no internet, DNS, timeout)
      debugPrint('[MpesaService] Network error: $e');
      throw MpesaException(
        'Could not reach the payment server. '
            'Check your internet connection and try again.',
      );
    }

    debugPrint('[MpesaService] Response ${response.statusCode}: ${response.body}');

    // Parse body regardless of status code so we can show the backend message
    Map<String, dynamic> data;
    try {
      data = jsonDecode(response.body) as Map<String, dynamic>;
    } catch (_) {
      throw MpesaException(
        'Unexpected response from payment server (status ${response.statusCode}).',
      );
    }

    if (response.statusCode != 200) {
      // Backend returned a structured error — show it directly
      final msg = data['error'] as String? ??
          'Payment failed (HTTP ${response.statusCode})';
      throw MpesaException(msg);
    }

    // Success — build the local transaction object
    return MpesaTransaction(
      id:                data['transactionId'] as String,
      userId:            userId,
      propertyId:        propertyId,
      type:              package.type,
      status:            TransactionStatus.pending,
      amount:            package.amount,
      phoneNumber:       phone,
      merchantRequestId: data['merchantRequestId'] as String? ?? '',
      checkoutRequestId: data['checkoutRequestId'] as String? ?? '',
      createdAt:         DateTime.now(),
    );
  }

  // ── Real-time Firestore stream ─────────────────────────────
  Stream<MpesaTransaction> transactionStream(String transactionId) {
    return _db
        .collection(_txCollection)
        .doc(transactionId)
        .snapshots()
        .map((snap) {
      if (!snap.exists) throw MpesaException('Transaction not found');
      return MpesaTransaction.fromMap(
          snap.data() as Map<String, dynamic>, snap.id);
    });
  }

  // ── Polling fallback ───────────────────────────────────────
  Future<TransactionStatus> queryStatus(String checkoutRequestId) async {
    try {
      final response = await http
          .get(
        Uri.parse(
            '$_backendUrl/api/mpesa/status?checkoutRequestId=$checkoutRequestId'),
        headers: {'Accept': 'application/json'},
      )
          .timeout(const Duration(seconds: 15));

      if (response.statusCode != 200) return TransactionStatus.pending;

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      return TransactionStatus.values.firstWhere(
            (s) => s.name == (data['status'] as String? ?? 'pending'),
        orElse: () => TransactionStatus.pending,
      );
    } catch (_) {
      return TransactionStatus.pending;
    }
  }

  // ── Transaction history ────────────────────────────────────
  Stream<List<MpesaTransaction>> userTransactions(String userId) {
    return _db
        .collection(_txCollection)
        .where('userId', isEqualTo: userId)
        .orderBy('createdAt', descending: true)
        .snapshots()
        .map((snap) => snap.docs
        .map((d) => MpesaTransaction.fromMap(d.data(), d.id))
        .toList());
  }

  // ── Single transaction ─────────────────────────────────────
  Future<MpesaTransaction?> getTransaction(String id) async {
    final doc = await _db.collection(_txCollection).doc(id).get();
    if (!doc.exists) return null;
    return MpesaTransaction.fromMap(doc.data()!, doc.id);
  }

  // ── Phone normalisation ────────────────────────────────────
  // Accepts: 0712345678 / +254712345678 / 254712345678 / 712345678
  // Returns: 254712345678  (Daraja format — no leading +)
  String _normalisePhone(String raw) {
    final digits = raw.replaceAll(RegExp(r'[^\d]'), '');
    if (digits.startsWith('254') && digits.length == 12) return digits;
    if (digits.startsWith('0')   && digits.length == 10) {
      return '254${digits.substring(1)}';
    }
    if (digits.length == 9) return '254$digits';
    // Already normalised or unusual format — return as-is
    return digits;
  }
}

// ── Custom exception ───────────────────────────────────────
class MpesaException implements Exception {
  final String message;
  const MpesaException(this.message);

  @override
  String toString() => message;
}