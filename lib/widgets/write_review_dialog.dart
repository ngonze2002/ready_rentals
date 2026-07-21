import 'package:flutter/material.dart';
import '../../core/theme/app_theme.dart';
import '../../core/constants/app_constants.dart';
import '../../core/services/review_service.dart';
import '../../models/review_model.dart';

class WriteReviewDialog extends StatefulWidget {
  final String propertyId;
  final String landlordId;
  final String reviewerName;
  final ReviewModel? existingReview;

  const WriteReviewDialog({
    super.key,
    required this.propertyId,
    required this.landlordId,
    required this.reviewerName,
    this.existingReview,
  });

  @override
  State<WriteReviewDialog> createState() => _WriteReviewDialogState();
}

class _WriteReviewDialogState extends State<WriteReviewDialog> {
  final _controller = TextEditingController();
  final _service = ReviewService();
  final _focusNode = FocusNode();

  late double _rating;
  bool _loading = false;

  bool get _isEditing => widget.existingReview != null;

  @override
  void initState() {
    super.initState();
    _rating = widget.existingReview?.rating ?? 5;
    _controller.text = widget.existingReview?.comment ?? '';
    if (_isEditing && _controller.text.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _focusNode.requestFocus();
      });
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    _focusNode.dispose();
    super.dispose();
  }

  void _showError(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.red.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 3),
      ),
    );
  }

  void _showSuccess(String message) {
    if (!mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor: Colors.green.shade700,
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        margin: const EdgeInsets.all(16),
        duration: const Duration(seconds: 2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Dialog(
      backgroundColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      child: Container(
        constraints: const BoxConstraints(maxWidth: 420, maxHeight: 520),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(20),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 30,
              offset: const Offset(0, 8),
            ),
          ],
        ),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              // ─── HEADER ───
              _buildHeader(),

              // ─── CONTENT ───
              Expanded(
                child: SingleChildScrollView(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 24),
                  child: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      // Rating Section
                      _buildRatingSection(),

                      const SizedBox(height: 24),

                      // Review Text Field
                      _buildReviewField(),
                    ],
                  ),
                ),
              ),

              // ─── ACTION BAR ───
              _buildActionBar(),
            ],
          ),
        ),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HEADER
  // ═══════════════════════════════════════════════════════════

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.fromLTRB(24, 20, 16, 16),
      decoration: BoxDecoration(
        color: AppColors.bg,
        border: Border(
          bottom: BorderSide(color: AppColors.border.withOpacity(0.5)),
        ),
      ),
      child: Row(
        children: [
          Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: AppColors.brand.withOpacity(0.1),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Icon(
              _isEditing ? Icons.edit_note_rounded : Icons.rate_review_outlined,
              color: AppColors.brand,
              size: 22,
            ),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  _isEditing ? 'Edit Your Review' : 'Write a Review',
                  style: AppText.h4.copyWith(fontSize: 17),
                ),
                const SizedBox(height: 2),
                Text(
                  _isEditing
                      ? 'Update your feedback for this property'
                      : 'Share your experience with this property',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter',
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: _loading ? null : () => Navigator.pop(context),
            icon: Icon(
              Icons.close_rounded,
              color: AppColors.textMuted,
              size: 20,
            ),
            splashRadius: 20,
          ),
        ],
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // RATING SECTION
  // ═══════════════════════════════════════════════════════════

  Widget _buildRatingSection() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          _getRatingLabel(),
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: AppColors.textPrimary,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(height: 12),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
          decoration: BoxDecoration(
            color: AppColors.brandLight,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: AppColors.brand.withOpacity(0.12),
              width: 0.5,
            ),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            mainAxisSize: MainAxisSize.min,
            children: List.generate(5, (index) {
              final star = index + 1;
              return GestureDetector(
                onTap: () => setState(() => _rating = star.toDouble()),
                child: AnimatedContainer(
                  duration: const Duration(milliseconds: 150),
                  margin: const EdgeInsets.symmetric(horizontal: 4),
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(
                    color: star <= _rating
                        ? Colors.amber.withOpacity(0.15)
                        : Colors.transparent,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(
                    star <= _rating
                        ? Icons.star_rounded
                        : Icons.star_border_rounded,
                    color: star <= _rating ? Colors.amber : Colors.grey.shade400,
                    size: 32,
                  ),
                ),
              );
            }),
          ),
        ),
      ],
    );
  }

  String _getRatingLabel() {
    switch (_rating.toInt()) {
      case 1:
        return 'Terrible';
      case 2:
        return 'Poor';
      case 3:
        return 'Average';
      case 4:
        return 'Very Good';
      case 5:
        return 'Excellent';
      default:
        return 'Rate your experience';
    }
  }

  // ═══════════════════════════════════════════════════════════
  // REVIEW TEXT FIELD
  // ═══════════════════════════════════════════════════════════

  Widget _buildReviewField() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Your Review',
          style: TextStyle(
            fontSize: 13,
            fontWeight: FontWeight.w600,
            color: AppColors.textSecondary,
            fontFamily: 'Inter',
          ),
        ),
        const SizedBox(height: 8),
        ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 100, maxHeight: 160),
          child: TextField(
            controller: _controller,
            focusNode: _focusNode,
            maxLines: null,
            expands: true,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            textAlignVertical: TextAlignVertical.top,
            style: TextStyle(
              fontSize: 14,
              color: AppColors.textPrimary,
              fontFamily: 'Inter',
              height: 1.5,
            ),
            decoration: InputDecoration(
              hintText: 'Tell others about your experience with this property...',
              hintStyle: TextStyle(
                fontSize: 14,
                color: AppColors.textMuted.withOpacity(0.6),
                fontFamily: 'Inter',
              ),
              filled: true,
              fillColor: AppColors.bg,
              contentPadding: const EdgeInsets.all(16),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border.withOpacity(0.5)),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.border.withOpacity(0.5)),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: BorderSide(color: AppColors.brand, width: 1.5),
              ),
              counterStyle: TextStyle(
                fontSize: 11,
                color: _controller.text.length >= 450
                    ? AppColors.danger
                    : AppColors.textMuted,
                fontFamily: 'Inter',
              ),
            ),
            onChanged: (_) => setState(() {}),
          ),
        ),
      ],
    );
  }

  // ═══════════════════════════════════════════════════════════
  // ACTION BAR
  // ═══════════════════════════════════════════════════════════

  Widget _buildActionBar() {
    return Container(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
      decoration: BoxDecoration(
        color: AppColors.white,
        border: Border(
          top: BorderSide(color: AppColors.border.withOpacity(0.5)),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Row(
          children: [
            // Delete button (only when editing)
            if (_isEditing) ...[
              _deleteButton(),
              const SizedBox(width: 10),
            ],

            // Cancel button
            Expanded(
              child: _cancelButton(),
            ),
            const SizedBox(width: 10),

            // Submit/Update button
            Expanded(
              flex: _isEditing ? 2 : 1,
              child: _submitButton(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _deleteButton() {
    return SizedBox(
      height: 48,
      child: OutlinedButton.icon(
        onPressed: _loading ? null : _handleDelete,
        icon: const Icon(Icons.delete_outline_rounded, size: 16),
        label: const Text('Delete'),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.danger,
          side: BorderSide(color: AppColors.danger.withOpacity(0.3)),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          minimumSize: const Size(0, 48),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
            fontSize: 13,
          ),
        ),
      ),
    );
  }

  Widget _cancelButton() {
    return SizedBox(
      height: 48,
      child: OutlinedButton(
        onPressed: _loading ? null : () => Navigator.pop(context),
        style: OutlinedButton.styleFrom(
          foregroundColor: AppColors.textSecondary,
          side: const BorderSide(color: AppColors.border),
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
            fontSize: 14,
          ),
        ),
        child: const Text('Cancel'),
      ),
    );
  }

  Widget _submitButton() {
    final isEnabled = !_loading && _controller.text.trim().isNotEmpty;

    return SizedBox(
      height: 48,
      child: ElevatedButton(
        onPressed: isEnabled ? _handleSubmit : null,
        style: ElevatedButton.styleFrom(
          backgroundColor: AppColors.brand,
          foregroundColor: Colors.white,
          elevation: 0,
          padding: const EdgeInsets.symmetric(horizontal: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
          ),
          disabledBackgroundColor: AppColors.brand.withOpacity(0.3),
          disabledForegroundColor: Colors.white.withOpacity(0.7),
          textStyle: const TextStyle(
            fontWeight: FontWeight.w600,
            fontFamily: 'Inter',
            fontSize: 14,
          ),
        ),
        child: _loading
            ? const SizedBox(
          width: 18,
          height: 18,
          child: CircularProgressIndicator(
            strokeWidth: 2,
            valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
          ),
        )
            : Text(_isEditing ? 'Update' : 'Submit'),
      ),
    );
  }

  // ═══════════════════════════════════════════════════════════
  // HANDLERS
  // ═══════════════════════════════════════════════════════════

  Future<void> _handleSubmit() async {
    setState(() => _loading = true);

    try {
      if (_isEditing) {
        await _service.updateReview(
          propertyId: widget.propertyId,
          landlordId: widget.landlordId,
          rating: _rating,
          comment: _controller.text.trim(),
        );
        _showSuccess('Review updated successfully!');
      } else {
        await _service.addReview(
          propertyId: widget.propertyId,
          landlordId: widget.landlordId,
          rating: _rating,
          comment: _controller.text.trim(),
          reviewerName: widget.reviewerName,
        );
        _showSuccess('Review submitted successfully!');
      }

      if (mounted) {
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) Navigator.pop(context);
      }
    } on Exception catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _handleDelete() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
        title: const Text('Delete Review?'),
        content: const Text(
          'This action cannot be undone. Your review will be permanently removed.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            style: FilledButton.styleFrom(
              backgroundColor: AppColors.danger,
            ),
            child: const Text('Delete'),
          ),
        ],
      ),
    );

    if (confirmed != true) return;

    setState(() => _loading = true);

    try {
      await _service.deleteReview(
        propertyId: widget.propertyId,
        landlordId: widget.landlordId,
      );
      _showSuccess('Review deleted successfully!');

      if (mounted) {
        await Future.delayed(const Duration(milliseconds: 800));
        if (mounted) Navigator.pop(context);
      }
    } on Exception catch (e) {
      _showError(e.toString().replaceAll('Exception: ', ''));
    } finally {
      if (mounted) setState(() => _loading = false);
    }
  }
}