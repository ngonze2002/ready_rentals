import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';

class HelpCentreScreen extends StatefulWidget {
  const HelpCentreScreen({super.key});

  @override
  State<HelpCentreScreen> createState() => _HelpCentreScreenState();
}

class _HelpCentreScreenState extends State<HelpCentreScreen> {
  final _searchCtrl = TextEditingController();
  String _query = '';
  int? _openIndex; // which FAQ is expanded

  @override
  void dispose() {
    _searchCtrl.dispose();
    super.dispose();
  }

  static const _categories = [
    _FaqCategory(
      icon: Icons.search_rounded,
      iconColor: AppColors.brand,
      title: 'Finding a property',
      faqs: [
        _Faq(
          q: 'How do I search for a house near me?',
          a: 'On the Home screen tap the search bar and type an estate, '
              'town, or landmark — e.g. "Zimmerman" or "Kasarani". '
              'You can also tap the Map icon in the bottom nav to browse '
              'listings visually with their rent prices pinned on the map.',
        ),
        _Faq(
          q: 'How do I filter by price and property type?',
          a: 'On the Search screen tap the filter icon (top right). '
              'You can set a minimum and maximum monthly rent, pick one '
              'or more property types (Bedsitter, 1 Bedroom, etc.), and '
              'select a specific county. Tap "Apply filters" to update results.',
        ),
        _Faq(
          q: 'What does the Verified badge mean?',
          a: 'A green Verified badge means our team has confirmed the '
              'property exists, checked the landlord\'s identity, and '
              'visited the location. Verified listings are safer and '
              'more trustworthy than unverified ones.',
        ),
        _Faq(
          q: 'Can I view listings without an account?',
          a: 'You need a free account to contact landlords and save '
              'favourites, but browsing listings and viewing the map '
              'does not require a sign-in.',
        ),
      ],
    ),
    _FaqCategory(
      icon: Icons.home_outlined,
      iconColor: AppColors.brand,
      title: 'For landlords',
      faqs: [
        _Faq(
          q: 'How do I add a listing?',
          a: 'From the Landlord Dashboard tap "Add listing" (green button '
              'or floating button). Fill in the 5-step form: property info, '
              'pricing, amenities, location (drop a pin on the map), and '
              'upload at least one photo. Tap "Publish listing" at the end.',
        ),
        _Faq(
          q: 'How do I mark a unit as Occupied or Vacant?',
          a: 'In the Landlord Dashboard find the listing and tap the '
              '"Mark as Occupied" or "Mark as Vacant" button at the bottom '
              'of the listing card. This updates instantly for all tenants.',
        ),
        _Faq(
          q: 'How many free listings do I get?',
          a: 'Every landlord account includes up to 3 free active listings. '
              'You can boost any listing to increase visibility.',
        ),
        _Faq(
          q: 'How do I get my listing verified?',
          a: 'After publishing, tap the listing in your dashboard and select '
              '"Request verification". Our team will contact you within 48 hours '
              'to arrange a physical inspection.',
        ),
      ],
    ),
    _FaqCategory(
      icon: Icons.bolt_rounded,
      iconColor: AppColors.accent,
      title: 'Boost & payments',
      faqs: [
        _Faq(
          q: 'What is a Boost and how does it work?',
          a: 'A Boost pushes your listing to the top of search results and '
              'adds a Featured badge on your card. Boosted listings get up to '
              '10× more views. Boosts last 7, 14, or 30 days depending on '
              'the package you choose.',
        ),
        _Faq(
          q: 'How do I pay for a Boost?',
          a: 'Payment is via M-Pesa STK Push. Tap Boost on any listing, '
              'select a package, enter your M-Pesa phone number, and tap '
              '"Pay via M-Pesa". You\'ll receive a PIN prompt on your phone. '
              'Enter your M-Pesa PIN to complete payment.',
        ),
        _Faq(
          q: 'I paid but my listing is not boosted. What do I do?',
          a: 'Wait up to 2 minutes — M-Pesa confirmations can be delayed. '
              'If the boost still hasn\'t activated after 5 minutes, go to '
              'Profile → Payment history to check the transaction status. '
              'If it shows "Completed" but the listing isn\'t boosted, '
              'contact us and share your M-Pesa receipt number.',
        ),
        _Faq(
          q: 'Can I get a refund?',
          a: 'Refunds are not available for completed boost payments. '
              'If a payment was deducted but the boost was never activated, '
              'contact us within 7 days with your M-Pesa receipt and we '
              'will resolve it.',
        ),
      ],
    ),
    _FaqCategory(
      icon: Icons.message_outlined,
      iconColor: AppColors.brand,
      title: 'Chat & viewings',
      faqs: [
        _Faq(
          q: 'How do I contact a landlord?',
          a: 'On any listing card or detail page tap "Chat" to open an '
              'in-app chat, "WhatsApp" to send a WhatsApp message, or '
              'the phone icon to call directly.',
        ),
        _Faq(
          q: 'How do I schedule a viewing?',
          a: 'In any chat thread tap the calendar icon next to the message '
              'input. Pick a date and tap "Send viewing request". The '
              'landlord will confirm and you\'ll see the viewing card in chat.',
        ),
        _Faq(
          q: 'Can a landlord see all my messages?',
          a: 'Chats are private between you and the specific landlord. '
              'Other tenants cannot see your conversations.',
        ),
      ],
    ),
    _FaqCategory(
      icon: Icons.account_circle_outlined,
      iconColor: AppColors.brand,
      title: 'Account & security',
      faqs: [
        _Faq(
          q: 'How do I reset my password?',
          a: 'On the login screen tap "Forgot password?" and enter your '
              'email. You\'ll receive a reset link within a few minutes. '
              'Check your spam folder if it doesn\'t arrive.',
        ),
        _Faq(
          q: 'How do I change my phone number?',
          a: 'Go to Profile → Edit profile. Update your phone number and '
              'tap "Save changes". Note: your M-Pesa payments are tied to '
              'your Safaricom number, not this profile phone field.',
        ),
        _Faq(
          q: 'How do I delete my account?',
          a: 'Go to Profile → Account actions → Delete account. '
              'Read the warning carefully — this permanently removes all '
              'your data and cannot be undone.',
        ),
      ],
    ),
  ];

  List<_IndexedFaq> get _filtered {
    if (_query.isEmpty) return [];
    final q = _query.toLowerCase();
    final results = <_IndexedFaq>[];
    var idx = 0;
    for (final cat in _categories) {
      for (final faq in cat.faqs) {
        if (faq.q.toLowerCase().contains(q) ||
            faq.a.toLowerCase().contains(q)) {
          results.add(_IndexedFaq(globalIndex: idx, faq: faq, category: cat.title));
        }
        idx++;
      }
    }
    return results;
  }

  @override
  Widget build(BuildContext context) {
    final isSearching = _query.isNotEmpty;
    final filtered = _filtered;

    return Scaffold(
      backgroundColor: AppColors.bg,
      appBar: AppBar(
        backgroundColor: AppColors.white,
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 18),
          onPressed: () => Navigator.pop(context),
        ),
        title: const Text('Help centre', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: Column(
        children: [
          // Search bar
          Container(
            color: AppColors.white,
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
            child: TextField(
              controller: _searchCtrl,
              onChanged: (v) => setState(() {
                _query = v;
                _openIndex = null;
              }),
              decoration: InputDecoration(
                hintText: 'Search help articles…',
                prefixIcon: const Icon(Icons.search_rounded,
                    color: AppColors.brand, size: 20),
                suffixIcon: _query.isNotEmpty
                    ? IconButton(
                  icon: const Icon(Icons.close, size: 18,
                      color: AppColors.textMuted),
                  onPressed: () => setState(() {
                    _searchCtrl.clear();
                    _query = '';
                  }),
                )
                    : null,
                filled: true,
                fillColor: AppColors.surfaceAlt,
                contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14, vertical: 12),
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide.none,
                ),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: BorderSide.none,
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                  borderSide: const BorderSide(
                      color: AppColors.brand, width: 1.5),
                ),
              ),
            ),
          ),

          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                if (isSearching) ...[
                  // Search results
                  if (filtered.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 48),
                      child: Column(
                        children: [
                          const Icon(Icons.search_off_outlined,
                              size: 48, color: AppColors.textMuted),
                          const SizedBox(height: 14),
                          Text('No results for "$_query"',
                              style: AppText.h4),
                          const SizedBox(height: 6),
                          const Text(
                            'Try different keywords or browse categories below.',
                            style: TextStyle(
                                fontSize: 13,
                                color: AppColors.textMuted,
                                fontFamily: 'Inter'),
                            textAlign: TextAlign.center,
                          ),
                        ],
                      ),
                    )
                  else
                    _buildFaqList(
                      filtered.map((r) => _Faq(
                        q: r.faq.q,
                        a: '${r.category}: ${r.faq.a}',
                      )).toList(),
                      startIndex: 0,
                    ),
                ] else ...[
                  // Category grid
                  Text('Browse by topic', style: AppText.h4),
                  const SizedBox(height: 12),
                  GridView.count(
                    crossAxisCount: 2,
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 10,
                    mainAxisSpacing: 10,
                    childAspectRatio: 2.4,
                    children: _categories.map((cat) {
                      return _CategoryChip(
                        category: cat,
                        onTap: () {
                          _searchCtrl.text = cat.title;
                          setState(() => _query = cat.title);
                        },
                      );
                    }).toList(),
                  ),
                  const SizedBox(height: 24),

                  // All FAQs expanded by category
                  for (final cat in _categories) ...[
                    _CategoryHeader(category: cat),
                    const SizedBox(height: 8),
                    _buildFaqList(cat.faqs,
                        startIndex: _globalStart(cat)),
                    const SizedBox(height: 20),
                  ],
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }

  int _globalStart(_FaqCategory cat) {
    var idx = 0;
    for (final c in _categories) {
      if (c == cat) return idx;
      idx += c.faqs.length;
    }
    return idx;
  }

  Widget _buildFaqList(List<_Faq> faqs, {required int startIndex}) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: faqs.asMap().entries.map((entry) {
          final localIdx = entry.key;
          final globalIdx = startIndex + localIdx;
          final faq = entry.value;
          final isOpen = _openIndex == globalIdx;
          final isLast = localIdx == faqs.length - 1;

          return Column(
            children: [
              InkWell(
                onTap: () => setState(() =>
                _openIndex = isOpen ? null : globalIdx),
                borderRadius: BorderRadius.vertical(
                  top: localIdx == 0
                      ? const Radius.circular(AppRadius.md)
                      : Radius.zero,
                  bottom: isLast
                      ? const Radius.circular(AppRadius.md)
                      : Radius.zero,
                ),
                child: Padding(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 16, vertical: 14),
                  child: Row(
                    children: [
                      Expanded(
                        child: Text(
                          faq.q,
                          style: TextStyle(
                            fontSize: 14,
                            fontWeight: isOpen
                                ? FontWeight.w600
                                : FontWeight.w500,
                            color: isOpen
                                ? AppColors.brand
                                : AppColors.textPrimary,
                            fontFamily: 'Inter',
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      AnimatedRotation(
                        turns: isOpen ? 0.5 : 0,
                        duration: const Duration(milliseconds: 200),
                        child: Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: 20,
                          color: isOpen
                              ? AppColors.brand
                              : AppColors.textMuted,
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              AnimatedCrossFade(
                duration: const Duration(milliseconds: 200),
                crossFadeState: isOpen
                    ? CrossFadeState.showSecond
                    : CrossFadeState.showFirst,
                firstChild: const SizedBox.shrink(),
                secondChild: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                  decoration: BoxDecoration(
                    color: AppColors.brandLight,
                    borderRadius: BorderRadius.vertical(
                      bottom: isLast
                          ? const Radius.circular(AppRadius.md)
                          : Radius.zero,
                    ),
                  ),
                  child: Text(
                    faq.a,
                    style: const TextStyle(
                      fontSize: 13,
                      color: AppColors.textSecondary,
                      fontFamily: 'Inter',
                      height: 1.6,
                    ),
                  ),
                ),
              ),
              if (!isLast)
                const Divider(
                    height: 0, color: AppColors.border),
            ],
          );
        }).toList(),
      ),
    );
  }
}

// ── Category chip ──────────────────────────────────────────
class _CategoryChip extends StatelessWidget {
  final _FaqCategory category;
  final VoidCallback onTap;
  const _CategoryChip({required this.category, required this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            Container(
              width: 32,
              height: 32,
              decoration: BoxDecoration(
                color: category.iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(category.icon,
                  size: 17, color: category.iconColor),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                category.title,
                style: const TextStyle(
                    fontSize: 12,
                    fontWeight: FontWeight.w600,
                    color: AppColors.textPrimary,
                    fontFamily: 'Inter'),
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

// ── Category header ────────────────────────────────────────
class _CategoryHeader extends StatelessWidget {
  final _FaqCategory category;
  const _CategoryHeader({required this.category});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Container(
          width: 28,
          height: 28,
          decoration: BoxDecoration(
            color: category.iconColor.withOpacity(0.1),
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
          child: Icon(category.icon,
              size: 15, color: category.iconColor),
        ),
        const SizedBox(width: 10),
        Text(category.title,
            style: AppText.h4.copyWith(fontSize: 15)),
      ],
    );
  }
}

// ── Data models ────────────────────────────────────────────
class _Faq {
  final String q;
  final String a;
  const _Faq({required this.q, required this.a});
}

class _FaqCategory {
  final IconData icon;
  final Color iconColor;
  final String title;
  final List<_Faq> faqs;
  const _FaqCategory({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.faqs,
  });
}

class _IndexedFaq {
  final int globalIndex;
  final _Faq faq;
  final String category;
  const _IndexedFaq(
      {required this.globalIndex,
        required this.faq,
        required this.category});
}