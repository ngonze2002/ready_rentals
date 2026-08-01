import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../../../core/theme/app_theme.dart';

class ContactUsScreen extends StatefulWidget {
  const ContactUsScreen({super.key});

  @override
  State<ContactUsScreen> createState() => _ContactUsScreenState();
}

class _ContactUsScreenState extends State<ContactUsScreen> {
  final _formKey   = GlobalKey<FormState>();
  final _nameCtrl  = TextEditingController();
  final _emailCtrl = TextEditingController();
  final _msgCtrl   = TextEditingController();
  String _category = 'General inquiry';
  bool _sending    = false;
  bool _sent       = false;

  @override
  void dispose() {
    _nameCtrl.dispose();
    _emailCtrl.dispose();
    _msgCtrl.dispose();
    super.dispose();
  }

  Future<void> _launch(String url) async {
    final uri = Uri.parse(url);
    try {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Could not open link')),
      );
    }
  }

  Future<void> _sendMessage() async {
    if (!_formKey.currentState!.validate()) return;
    setState(() => _sending = true);
    try {
      await FirebaseFirestore.instance.collection('contact_requests').add({
        'uid': FirebaseAuth.instance.currentUser?.uid,
        'name': _nameCtrl.text.trim(),
        'email': _emailCtrl.text.trim(),
        'category': _category,
        'message': _msgCtrl.text.trim(),
        'status': 'new',
        'createdAt': FieldValue.serverTimestamp(),
      });
      if (!mounted) return;
      setState(() { _sending = false; _sent = true; });
    } catch (e) {
      if (!mounted) return;
      setState(() => _sending = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Failed to send: $e')),
      );
    }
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
        title: const Text('Contact us', style: AppText.h4),
        bottom: PreferredSize(
          preferredSize: const Size.fromHeight(0.5),
          child: Container(height: 0.5, color: AppColors.border),
        ),
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Hero
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                gradient: const LinearGradient(
                  colors: [Color(0xFF1B7A4D), Color(0xFF2EA06A)],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: const [
                  Icon(Icons.support_agent_rounded,
                      size: 32, color: Colors.white),
                  SizedBox(height: 10),
                  Text(
                    'We\'re here to help',
                    style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.w700,
                        color: Colors.white,
                        fontFamily: 'Inter'),
                  ),
                  SizedBox(height: 4),
                  Text(
                    'Our team is available Monday–Saturday,\n8 AM – 6 PM EAT.',
                    style: TextStyle(
                        fontSize: 13,
                        color: Colors.white70,
                        fontFamily: 'Inter',
                        height: 1.5),
                  ),
                ],
              ),
            ),

            const SizedBox(height: 24),
            const Text('Reach us directly', style: AppText.h4),
            const SizedBox(height: 12),

            // Contact channels
            _ContactChannel(
              icon: Icons.phone_outlined,
              iconColor: AppColors.brand,
              label: 'Call us',
              value: '+254 769 111 669',
              subtitle: 'Mon–Sat · 8 AM–6 PM EAT',
              onTap: () => _launch('tel:+254769111669'),
            ),
            const SizedBox(height: 10),
            _ContactChannel(
              icon: Icons.chat_bubble_outline_rounded,
              iconColor: const Color(0xFF25D366),
              label: 'WhatsApp',
              value: '+254 769 111 669',
              subtitle: 'Fastest response',
              onTap: () => _launch(
                'https://wa.me/254769111669?text='
                    'Hello ReadyRentals, I need help with my account.',
              ),
            ),
            const SizedBox(height: 10),
            _ContactChannel(
              icon: Icons.email_outlined,
              iconColor: AppColors.info,
              label: 'Email',
              value: 'readyrentals@gmail.com',
              subtitle: 'Reply within 24 hours',
              onTap: () => _launch(
                'mailto:readyreantals@gmail.com'
                    '?subject=ReadyRentals Support Request',
              ),
            ),

            const SizedBox(height: 28),

            // Message form
            if (_sent)
              _SentConfirmation(onDone: () => Navigator.pop(context))
            else ...[
              const Text('Send us a message', style: AppText.h4),
              const SizedBox(height: 4),
              const Text(
                'Fill in the form and we\'ll get back to you.',
                style: TextStyle(
                    fontSize: 13,
                    color: AppColors.textMuted,
                    fontFamily: 'Inter'),
              ),
              const SizedBox(height: 16),

              Form(
                key: _formKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    _label('Your name'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _nameCtrl,
                      textCapitalization: TextCapitalization.words,
                      decoration: const InputDecoration(
                          hintText: 'e.g. Amina Wanjiru'),
                      validator: (v) => v != null && v.trim().length >= 2
                          ? null
                          : 'Enter your name',
                    ),
                    const SizedBox(height: 14),

                    _label('Email address'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      decoration: const InputDecoration(
                          hintText: 'name@email.com'),
                      validator: (v) =>
                      v != null && v.contains('@')
                          ? null
                          : 'Enter a valid email',
                    ),
                    const SizedBox(height: 14),

                    _label('Topic'),
                    const SizedBox(height: 6),
                    DropdownButtonFormField<String>(
                      value: _category,
                      decoration: const InputDecoration(),
                      items: const [
                        'General inquiry',
                        'Listing issue',
                        'Payment / M-Pesa',
                        'Account problem',
                        'Report a bug',
                        'Other',
                      ]
                          .map((c) => DropdownMenuItem(
                        value: c,
                        child: Text(c,
                            style: const TextStyle(
                                fontSize: 14,
                                fontFamily: 'Inter')),
                      ))
                          .toList(),
                      onChanged: (v) =>
                          setState(() => _category = v ?? _category),
                    ),
                    const SizedBox(height: 14),

                    _label('Message'),
                    const SizedBox(height: 6),
                    TextFormField(
                      controller: _msgCtrl,
                      maxLines: 5,
                      textCapitalization: TextCapitalization.sentences,
                      decoration: const InputDecoration(
                        hintText:
                        'Describe your issue in as much detail as possible…',
                      ),
                      validator: (v) =>
                      v != null && v.trim().length >= 20
                          ? null
                          : 'Please write at least 20 characters',
                    ),
                    const SizedBox(height: 20),

                    ElevatedButton(
                      onPressed: _sending ? null : _sendMessage,
                      child: _sending
                          ? const SizedBox(
                        width: 20,
                        height: 20,
                        child: CircularProgressIndicator(
                            strokeWidth: 2, color: Colors.white),
                      )
                          : const Text('Send message'),
                    ),
                  ],
                ),
              ),
            ],
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }

  Widget _label(String text) => Text(text,
      style: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w500,
          color: AppColors.textSecondary,
          fontFamily: 'Inter'));
}

// ── Contact channel tile ───────────────────────────────────
class _ContactChannel extends StatelessWidget {
  final IconData icon;
  final Color iconColor;
  final String label;
  final String value;
  final String subtitle;
  final VoidCallback onTap;

  const _ContactChannel({
    required this.icon,
    required this.iconColor,
    required this.label,
    required this.value,
    required this.subtitle,
    required this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: AppColors.white,
          borderRadius: BorderRadius.circular(AppRadius.md),
          border: Border.all(color: AppColors.border, width: 0.5),
        ),
        child: Row(
          children: [
            Container(
              width: 42,
              height: 42,
              decoration: BoxDecoration(
                color: iconColor.withOpacity(0.1),
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Icon(icon, size: 20, color: iconColor),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(label,
                      style: const TextStyle(
                          fontSize: 12,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter')),
                  const SizedBox(height: 1),
                  Text(value,
                      style: const TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w600,
                          color: AppColors.textPrimary,
                          fontFamily: 'Inter')),
                  Text(subtitle,
                      style: const TextStyle(
                          fontSize: 11,
                          color: AppColors.textMuted,
                          fontFamily: 'Inter')),
                ],
              ),
            ),
            const Icon(Icons.arrow_forward_ios_rounded,
                size: 14, color: AppColors.textMuted),
          ],
        ),
      ),
    );
  }
}

// ── Success state ──────────────────────────────────────────
class _SentConfirmation extends StatelessWidget {
  final VoidCallback onDone;
  const _SentConfirmation({required this.onDone});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: AppColors.white,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border, width: 0.5),
      ),
      child: Column(
        children: [
          Container(
            width: 64,
            height: 64,
            decoration: BoxDecoration(
              color: AppColors.brandLight,
              shape: BoxShape.circle,
            ),
            child: const Icon(Icons.check_rounded,
                size: 32, color: AppColors.brand),
          ),
          const SizedBox(height: 16),
          const Text('Message sent!', style: AppText.h3),
          const SizedBox(height: 8),
          const Text(
            'We\'ll get back to you within 24 hours.\n'
                'Check your email for our reply.',
            style: TextStyle(
                fontSize: 13,
                color: AppColors.textMuted,
                fontFamily: 'Inter',
                height: 1.5),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          ElevatedButton(
            onPressed: onDone,
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }
}