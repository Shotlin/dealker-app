import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/core/theme/app_colors.dart';
import 'package:dealker_app/features/cart/presentation/widgets/cart_ui.dart'
    show jakarta;
import 'package:dealker_app/features/profile/data/account_deletion_repository.dart';
import 'package:dealker_app/features/profile/presentation/providers/account_deletion_providers.dart';
import 'package:dealker_app/routing/route_names.dart';
import 'package:dealker_app/shared/widgets/web_service_frame.dart';

class DeleteAccountScreen extends ConsumerStatefulWidget {
  const DeleteAccountScreen({super.key});

  @override
  ConsumerState<DeleteAccountScreen> createState() => _DeleteAccountScreenState();
}

class _DeleteAccountScreenState extends ConsumerState<DeleteAccountScreen> {
  final _confirmation = TextEditingController();
  DeletionCheck? _eligibility;
  String? _reason;
  bool _submitting = false;
  bool _deleted = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void dispose() {
    _confirmation.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    setState(() {
      _eligibility = null;
      _error = null;
    });
    try {
      final result = await ref.read(accountDeletionRepositoryProvider).check();
      if (mounted) setState(() => _eligibility = result);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _error = 'We couldn’t check your account. Please try again.';
      });
    }
  }

  Future<void> _submit() async {
    if (_submitting ||
        _eligibility?.canDelete != true ||
        _confirmation.text != 'DELETE') {
      return;
    }

    final signOut = ref.read(accountDeletionSignOutProvider);
    final router = GoRouter.of(context);
    final messenger = ScaffoldMessenger.of(context);
    FocusScope.of(context).unfocus();
    setState(() {
      _submitting = true;
      _error = null;
    });

    try {
      await ref.read(accountDeletionRepositoryProvider).delete(reason: _reason);
    } on AccountDeletionBlocked catch (error) {
      if (!mounted) return;
      _confirmation.clear();
      setState(() {
        _submitting = false;
        _eligibility = DeletionCheck(
          canDelete: false,
          blockers: error.blockers,
        );
      });
      return;
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'We couldn’t confirm deletion. Please try again.';
      });
      return;
    }

    if (mounted) setState(() => _deleted = true);
    await _finishSignOut(signOut, router, messenger);
  }

  Future<void> _retrySignOut() => _finishSignOut(
        ref.read(accountDeletionSignOutProvider),
        GoRouter.of(context),
        ScaffoldMessenger.of(context),
      );

  Future<void> _finishSignOut(
    Future<void> Function() signOut,
    GoRouter router,
    ScaffoldMessengerState messenger,
  ) async {
    if (mounted) {
      setState(() {
        _submitting = true;
        _error = null;
      });
    }

    try {
      await signOut();
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _submitting = false;
        _error = 'We couldn’t finish signing out on this device. Please try again.';
      });
      return;
    }

    if (!messenger.mounted) return;
    router.go(RouteNames.phone);
    messenger.showSnackBar(
      const SnackBar(content: Text('Your account has been deleted.')),
    );
  }

  Future<void> _openPolicy() async {
    final uri = Uri.parse('${ApiConstants.webBaseUrl}/privacy#data-deletion');
    final messenger = ScaffoldMessenger.of(context);
    try {
      if (await launchUrl(
        uri,
        mode: kIsWeb ? LaunchMode.platformDefault : LaunchMode.inAppWebView,
      )) {
        return;
      }
    } catch (_) {
      // Offer the address when a browser cannot be opened.
    }
    if (mounted) {
      messenger.showSnackBar(
        SnackBar(content: Text('Open the Privacy Policy at $uri.')),
      );
    }
  }

  Future<void> _openBlocker(String path) async {
    await context.push<void>(path);
    if (mounted) await _check();
  }

  List<(String, String)> _actions(String type) => switch (type) {
        'ACTIVE_ORDERS' || 'OPEN_RETURNS_OR_DISPUTES' => const [
            ('View orders', RouteNames.orders),
          ],
        'WALLET_BALANCE' => const [('Open wallet', RouteNames.wallet)],
        'OPEN_AUCTION_BID_OR_WIN' => const [('View auctions', RouteNames.auctions)],
        'OPEN_SELL_OR_REPAIR' => const [
            ('View sell requests', '/sell'),
            ('View repair requests', '/repair/mine'),
          ],
        _ => const [],
      };

  @override
  Widget build(BuildContext context) {
    final scaffold = Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        title: const Text('Delete account'),
        backgroundColor: Colors.white,
        automaticallyImplyLeading: !_submitting && !_deleted,
      ),
      body: SafeArea(
        top: false,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 32),
          children: _buildContent(),
        ),
      ),
    );
    return PopScope(
      canPop: !_submitting && !_deleted,
      child: WebServiceFrame(panelColor: Colors.white, child: scaffold),
    );
  }

  List<Widget> _buildContent() {
    final eligibility = _eligibility;
    final error = _error;
    if (_deleted) {
      return [
        _heading('Your account has been deleted'),
        const SizedBox(height: 12),
        if (_submitting) const LinearProgressIndicator(),
        if (error != null) ...[
          _errorText(error),
          OutlinedButton(
            onPressed: _retrySignOut,
            child: const Text('Retry sign-out'),
          ),
        ],
      ];
    }

    if (eligibility == null) {
      return [
        if (error == null) ...[
          const LinearProgressIndicator(),
          const SizedBox(height: 12),
          const Text('Checking whether your account can be deleted…'),
        ] else ...[
          _errorText(error),
          OutlinedButton(onPressed: _check, child: const Text('Try again')),
        ],
      ];
    }

    if (!eligibility.canDelete) {
      return [
        _heading('Resolve these issues first'),
        const SizedBox(height: 12),
        if (eligibility.blockers.isEmpty)
          const Text(
            'Your account can’t be deleted right now. Check again later.',
          ),
        for (final blocker in eligibility.blockers) ...[
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(blocker.message),
                  for (final (label, path) in _actions(blocker.type))
                    TextButton(
                      onPressed: () => _openBlocker(path),
                      child: Text(label),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 8),
        ],
        OutlinedButton(onPressed: _check, child: const Text('Check again')),
      ];
    }

    const reasons = [
      'No longer needed',
      'Privacy concerns',
      'Trouble using the app',
    ];
    return [
      _heading('What we delete'),
      const SizedBox(height: 8),
      const Text(
        'We remove your profile details and photos, saved addresses, device tokens '
        'and push subscriptions, wishlist, cart, saved searches, recent '
        'history, referral links to you, and support attachments. We remove '
        'device photos and IMEI media from sell, exchange and repair requests '
        'that have no open dispute.',
      ),
      const SizedBox(height: 20),
      _heading('What we keep'),
      const SizedBox(height: 8),
      const Text(
        'We keep minimal, de-identified order, invoice, payment, refund and '
        'wallet records for legal and tax obligations. For seller accounts, '
        'we also keep verification and payout records for the required period. '
        'We keep a salted hash of your phone number to prevent fraud. '
        'Copies in backups expire through normal rotation within 35 days.',
      ),
      Align(
        alignment: Alignment.centerLeft,
        child: TextButton(
          onPressed: _openPolicy,
          child: const Text('Privacy Policy · Data deletion'),
        ),
      ),
      const SizedBox(height: 20),
      _heading('Reason for leaving (optional)'),
      const SizedBox(height: 8),
      Wrap(
        spacing: 8,
        runSpacing: 4,
        children: [
          for (final reason in reasons)
            ChoiceChip(
              label: Text(reason),
              selected: _reason == reason,
              onSelected: _submitting
                  ? null
                  : (selected) {
                      setState(() => _reason = selected ? reason : null);
                    },
            ),
        ],
      ),
      const SizedBox(height: 24),
      _heading('Confirm permanent deletion'),
      const SizedBox(height: 8),
      const Text('This is permanent. Type DELETE to confirm.'),
      const SizedBox(height: 12),
      TextField(
        controller: _confirmation,
        enabled: !_submitting,
        textCapitalization: TextCapitalization.characters,
        autocorrect: false,
        enableSuggestions: false,
        decoration: const InputDecoration(
          labelText: 'Confirmation',
          hintText: 'DELETE',
          border: OutlineInputBorder(),
        ),
        onChanged: (_) => setState(() {}),
      ),
      const SizedBox(height: 12),
      if (error != null) ...[_errorText(error), const SizedBox(height: 12)],
      if (_submitting) const LinearProgressIndicator(),
      FilledButton(
        style: FilledButton.styleFrom(
          backgroundColor: AppColors.errorRed,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(48),
        ),
        onPressed: _submitting || _confirmation.text != 'DELETE' ? null : _submit,
        child: Text(
          _submitting ? 'Deleting account…' : 'Permanently delete account',
        ),
      ),
    ];
  }

  Widget _heading(String text) => Text(text, style: jakarta(18));

  Widget _errorText(String text) => Semantics(
        liveRegion: true,
        child: Text(text, style: const TextStyle(color: AppColors.errorRed)),
      );
}
