import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../../../core/theme/app_theme.dart';
import '../../../core/services/app_provider.dart';
import '../../../models/property_model.dart';

class ReportFakeListingScreen extends StatefulWidget {
  final PropertyModel property;

  const ReportFakeListingScreen({
    super.key,
    required this.property,
  });

  @override
  State<ReportFakeListingScreen> createState() =>
      _ReportFakeListingScreenState();
}

class _ReportFakeListingScreenState extends State<ReportFakeListingScreen> {
  final _formKey = GlobalKey<FormState>();
  final _detailsCtrl = TextEditingController();

  String? _reason;
  bool _submitting = false;
  bool _submitted = false;

  static const _reasons = [
    'Property does not exist at the stated location',
    'Photos are stock images / not the actual property',
    'Landlord requested money before viewing',
    'Listing price changed after contact',
    'Duplicate listing — already on the platform',
    'Landlord is unresponsive / phone is off',
    'Suspicious or misleading description',
    'Other',
  ];

  @override
  void dispose() {
    _detailsCtrl.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (!_formKey.currentState!.validate()) return;
    if (_reason == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a reason')),
      );
      return;
    }

    setState(() => _submitting = true);

    try {
      final uid = context.read<AppProvider>().currentUser?.uid ?? '';
      final name = context.read<AppProvider>().currentUser?.fullName ?? '';

      if (uid.isEmpty) {
        throw Exception('You must be signed in to submit a report');
      }

      final p = widget.property;
      final reportId = '${p.id}_$uid';

      final batch = FirebaseFirestore.instance.batch();

      final reportRef =
      FirebaseFirestore.instance.collection('reports').doc(reportId);

      batch.set(
        reportRef,
        {
          // Reporter
          'reporterUid': uid,
          'reporterName': name,

          // Property snapshot
          'propertyId': p.id,
          'propertyTitle': p.title,
          'propertyType': p.propertyType.toString(),
          'rent': p.rent,
          'county': p.county,
          'town': p.town,
          'estate': p.estate,
          'thumbnail': p.imageUrls.isNotEmpty ? p.imageUrls.first : null,
          'isBoosted': p.isBoosted,

          // Landlord snapshot
          'landlordId': p.landlordId,
          'landlordName': p.landlordName,

          // Report content
          'reason': _reason,
          'details': _detailsCtrl.text.trim(),

          // Admin workflow
          'status': 'open',
          'priority': p.isBoosted ? 'high' : 'normal',
          'reviewedBy': null,
          'reviewedAt': null,
          'resolution': null,
          'adminNotes': null,

          'createdAt': FieldValue.serverTimestamp(),
          'updatedAt': FieldValue.serverTimestamp(),
        },
        SetOptions(merge: true),
      );

      // Increment counters on the property doc
      final propertyRef =
      FirebaseFirestore.instance.collection('properties').doc(p.id);

      batch.update(propertyRef, {
        'reportCount': FieldValue.increment(1),
        'lastReportedAt': FieldValue.serverTimestamp(),
      });

      await batch.commit();

      if (!mounted) return;
      setState(() {
        _submitting = false;
        _submitted = true;
      });
    } catch (e) {
      if (!mounted) return;
      setState(() => _submitting = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Submission failed: ${e.toString()}')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.property;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Report a fake listing', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: _submitted
          ? _SuccessView(onDone: () => Navigator.pop(context))
          : SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Info banner
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.dangerLight,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border: Border.all(
                    color: const Color(0xFFF5C6C6), width: 0.5),
              ),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.shield_outlined,
                      size: 18, color: AppColors.danger),
                  SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Reports are reviewed by our team within 24 hours. '
                          'Confirmed fake listings are removed and the landlord is '
                          'permanently banned from the platform.',
                      style: TextStyle(
                          fontSize: 13,
                          color: AppColors.danger,
                          fontFamily: 'Inter',
                          height: 1.5),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // ── Read-only property card ──
            Container(
              padding: const EdgeInsets.all(14),
              decoration: BoxDecoration(
                color: AppColors.white,
                borderRadius: BorderRadius.circular(AppRadius.md),
                border:
                Border.all(color: AppColors.border, width: 0.5),
              ),
              child: Row(
                children: [
                  ClipRRect(
                    borderRadius:
                    BorderRadius.circular(AppRadius.sm),
                    child: p.imageUrls.isNotEmpty
                        ? Image.network(
                      p.imageUrls.first,
                      width: 56,
                      height: 56,
                      fit: BoxFit.cover,
                      errorBuilder: (_, __, ___) =>
                          _placeholder(),
                    )
                        : _placeholder(),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: [
                        Text(
                          p.title,
                          style: const TextStyle(
                            fontSize: 14,
                            fontWeight: FontWeight.w600,
                            fontFamily: 'Inter',
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          '${p.estate}, ${p.county}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textMuted,
                            fontFamily: 'Inter',
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'Listed by ${p.landlordName}',
                          style: const TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 24),

            Form(
              key: _formKey,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  // Reason
                  _label('Reason for report'),
                  const SizedBox(height: 10),
                  ...List.generate(_reasons.length, (i) {
                    final r = _reasons[i];
                    final selected = _reason == r;
                    return GestureDetector(
                      onTap: () => setState(() => _reason = r),
                      child: AnimatedContainer(
                        duration:
                        const Duration(milliseconds: 150),
                        margin: const EdgeInsets.only(bottom: 8),
                        padding: const EdgeInsets.symmetric(
                            horizontal: 14, vertical: 12),
                        decoration: BoxDecoration(
                          color: selected
                              ? AppColors.dangerLight
                              : AppColors.white,
                          borderRadius: BorderRadius.circular(
                              AppRadius.md),
                          border: Border.all(
                            color: selected
                                ? AppColors.danger
                                : AppColors.border,
                            width: selected ? 1.5 : 0.5,
                          ),
                        ),
                        child: Row(
                          children: [
                            AnimatedContainer(
                              duration: const Duration(
                                  milliseconds: 150),
                              width: 20,
                              height: 20,
                              decoration: BoxDecoration(
                                color: selected
                                    ? AppColors.danger
                                    : Colors.transparent,
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: selected
                                      ? AppColors.danger
                                      : AppColors.border,
                                  width: 1.5,
                                ),
                              ),
                              child: selected
                                  ? const Icon(
                                  Icons.check_rounded,
                                  size: 12,
                                  color: Colors.white)
                                  : null,
                            ),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Text(r,
                                  style: TextStyle(
                                      fontSize: 13,
                                      fontWeight: selected
                                          ? FontWeight.w600
                                          : FontWeight.w400,
                                      color: selected
                                          ? AppColors.danger
                                          : AppColors.textPrimary,
                                      fontFamily: 'Inter')),
                            ),
                          ],
                        ),
                      ),
                    );
                  }),

                  const SizedBox(height: 16),

                  // Additional details
                  _label('Additional details (optional)'),
                  const SizedBox(height: 6),
                  TextFormField(
                    controller: _detailsCtrl,
                    maxLines: 4,
                    textCapitalization:
                    TextCapitalization.sentences,
                    decoration: const InputDecoration(
                      hintText:
                      'Describe what happened — e.g. what was different '
                          'from the listing when you visited, any amounts '
                          'requested, dates, etc.',
                    ),
                  ),
                  const SizedBox(height: 8),

                  // Privacy note
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: AppColors.surfaceAlt,
                      borderRadius:
                      BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      crossAxisAlignment:
                      CrossAxisAlignment.start,
                      children: const [
                        Icon(Icons.lock_outline,
                            size: 14,
                            color: AppColors.textMuted),
                        SizedBox(width: 8),
                        Expanded(
                          child: Text(
                            'Your identity is kept private. '
                                'The landlord will not be told who filed this report.',
                            style: TextStyle(
                                fontSize: 11,
                                color: AppColors.textMuted,
                                fontFamily: 'Inter',
                                height: 1.4),
                          ),
                        ),
                      ],
                    ),
                  ),

                  const SizedBox(height: 24),

                  ElevatedButton(
                    onPressed: _submitting ? null : _submit,
                    style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.danger),
                    child: _submitting
                        ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(
                          strokeWidth: 2,
                          color: Colors.white),
                    )
                        : const Text('Submit report'),
                  ),
                  const SizedBox(height: 32),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _placeholder() {
    return Container(
      width: 56,
      height: 56,
      color: AppColors.surfaceAlt,
      child: const Icon(Icons.home_outlined,
          size: 24, color: AppColors.textMuted),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          fontFamily: 'Inter'));
}

// ── Success state ──────────────────────────────────────────
class _SuccessView extends StatelessWidget {
  final VoidCallback onDone;
  const _SuccessView({required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Container(
            width: 80,
            height: 80,
            decoration: BoxDecoration(
              color: AppColors.dangerLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.flag_rounded,
                size: 40, color: AppColors.danger),
          ),
          const SizedBox(height: 24),
          const Text('Report submitted', style: AppText.h2,
              textAlign: TextAlign.center),
          const SizedBox(height: 10),
          const Text(
            'Thank you for helping keep ReadyRentals safe. '
                'Our team will review your report within 24 hours and take action.',
            style: TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
                fontFamily: 'Inter',
                height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          ElevatedButton(
            onPressed: onDone,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}