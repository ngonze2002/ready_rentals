import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../../core/theme/app_theme.dart';

class RateAppScreen extends StatefulWidget {
  const RateAppScreen({super.key});

  @override
  State<RateAppScreen> createState() => _RateAppScreenState();
}

class _RateAppScreenState extends State<RateAppScreen> {
  int _stars = 0;
  final _reviewCtrl = TextEditingController();
  bool _submitting  = false;
  bool _submitted   = false;

  // Replace with your real Play Store / App Store app ID
  static const _playStoreUrl =
      'market://details?id=com.readyrentals.app';
  static const _playStoreWebUrl =
      'https://play.google.com/store/apps/details?id=com.readyrentals.app';

  @override
  void dispose() {
    _reviewCtrl.dispose();
    super.dispose();
  }

  Future<void> _openStore() async {
    try {
      await launchUrl(Uri.parse(_playStoreUrl),
          mode: LaunchMode.externalApplication);
    } catch (_) {
      try {
        await launchUrl(Uri.parse(_playStoreWebUrl),
            mode: LaunchMode.externalApplication);
      } catch (e) {
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Could not open Play Store')),
        );
      }
    }
  }

  Future<void> _submit() async {
    if (_stars == 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Please select a star rating')),
      );
      return;
    }
    setState(() => _submitting = true);
    // Simulate saving — replace with real API call
    await Future.delayed(const Duration(milliseconds: 800));
    if (!mounted) return;
    setState(() { _submitting = false; _submitted = true; });

    // High rating → prompt to leave a Play Store review
    if (_stars >= 4) {
      await Future.delayed(const Duration(milliseconds: 600));
      if (!mounted) return;
      _showStorePrompt();
    }
  }

  void _showStorePrompt() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (_) => Container(
        padding: const EdgeInsets.fromLTRB(24, 20, 24, 36),
        decoration: const BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 36,
              height: 4,
              margin: const EdgeInsets.only(bottom: 20),
              decoration: BoxDecoration(
                color: AppColors.border,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const Text('🎉', style: TextStyle(fontSize: 36)),
            const SizedBox(height: 14),
            const Text(
              'Rate us on the Play Store',
              style: AppText.h3,
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            const Text(
              'Your 5-star review helps other Kenyans find ReadyRentals '
                  'and helps us grow.',
              style: TextStyle(
                  fontSize: 13,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.5),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            ElevatedButton.icon(
              onPressed: () {
                Navigator.pop(context);
                _openStore();
              },
              icon: const Icon(Icons.star_rounded, size: 18),
              label: const Text('Rate on Play Store'),
            ),
            const SizedBox(height: 10),
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Maybe later',
                  style: TextStyle(color: AppColors.textMuted)),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Rate ReadyRentals', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: _submitted ? _SubmittedView(stars: _stars, onDone: () => Navigator.pop(context)) : Column(
          crossAxisAlignment: CrossAxisAlignment.center,
          children: [
            const SizedBox(height: 16),

            // App icon
            Container(
              width: 80,
              height: 80,
              decoration: BoxDecoration(
                color: AppColors.brand,
                borderRadius: BorderRadius.circular(20),
                boxShadow: [
                  BoxShadow(
                    color: AppColors.brand.withOpacity(0.3),
                    blurRadius: 16,
                    offset: const Offset(0, 6),
                  ),
                ],
              ),
              child: const Icon(Icons.home_rounded,
                  size: 40, color: Colors.white),
            ),
            const SizedBox(height: 20),

            const Text('How are we doing?', style: AppText.h2,
                textAlign: TextAlign.center),
            const SizedBox(height: 8),
            const Text(
              'Your feedback helps us build a better\nrental experience for Kenya.',
              style: TextStyle(
                  fontSize: 14,
                  color: AppColors.textMuted,
                  fontFamily: 'Inter',
                  height: 1.5),
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 32),

            // Star selector
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: List.generate(5, (i) {
                final filled = i < _stars;
                return GestureDetector(
                  onTap: () => setState(() => _stars = i + 1),
                  child: Padding(
                    padding:
                    const EdgeInsets.symmetric(horizontal: 6),
                    child: AnimatedSwitcher(
                      duration: const Duration(milliseconds: 200),
                      transitionBuilder: (child, anim) =>
                          ScaleTransition(scale: anim, child: child),
                      child: Icon(
                        filled
                            ? Icons.star_rounded
                            : Icons.star_outline_rounded,
                        key: ValueKey(filled),
                        size: 44,
                        color: filled
                            ? const Color(0xFFFFB300)
                            : AppColors.border,
                      ),
                    ),
                  ),
                );
              }),
            ),

            const SizedBox(height: 12),

            // Rating label
            AnimatedSwitcher(
              duration: const Duration(milliseconds: 200),
              child: Text(
                _starLabel,
                key: ValueKey(_stars),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: _stars > 0
                      ? const Color(0xFFFFB300)
                      : AppColors.textMuted,
                  fontFamily: 'Inter',
                ),
              ),
            ),

            const SizedBox(height: 28),

            // Review text
            if (_stars > 0) ...[
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  _stars >= 4
                      ? 'What do you love most? (optional)'
                      : 'What can we improve? (optional)',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w500,
                      color: AppColors.textSecondary,
                      fontFamily: 'Inter'),
                ),
              ),
              const SizedBox(height: 8),
              TextFormField(
                controller: _reviewCtrl,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                decoration: InputDecoration(
                  hintText: _stars >= 4
                      ? 'e.g. Easy to find houses near me…'
                      : 'e.g. Search results could be more accurate…',
                ),
              ),
              const SizedBox(height: 20),
              ElevatedButton(
                onPressed: _submitting ? null : _submit,
                child: _submitting
                    ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.white))
                    : const Text('Submit rating'),
              ),
            ],

            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  String get _starLabel {
    switch (_stars) {
      case 1: return 'Poor';
      case 2: return 'Fair';
      case 3: return 'Good';
      case 4: return 'Great';
      case 5: return 'Excellent!';
      default: return 'Tap to rate';
    }
  }
}

class _SubmittedView extends StatelessWidget {
  final int stars;
  final VoidCallback onDone;
  const _SubmittedView({required this.stars, required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 40),
      child: Column(
        children: [
          Text(
            stars >= 4 ? '🎉' : '🙏',
            style: const TextStyle(fontSize: 56),
          ),
          const SizedBox(height: 20),
          Text(
            stars >= 4 ? 'Thank you!' : 'Thanks for the feedback',
            style: AppText.h2,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 10),
          Text(
            stars >= 4
                ? 'We\'re glad you\'re enjoying ReadyRentals. '
                'Consider leaving a review on the Play Store!'
                : 'We appreciate your honesty. We\'ll use your '
                'feedback to improve the app.',
            style: const TextStyle(
                fontSize: 14,
                color: AppColors.textMuted,
                fontFamily: 'Inter',
                height: 1.6),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 28),
          ElevatedButton(
            onPressed: onDone,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}