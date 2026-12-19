import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:dealker_app/features/refund_requests/presentation/widgets/return_ui.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/shared/widgets/media_gallery.dart';

final _submissionProvider =
    FutureProvider.autoDispose.family<Map<String, dynamic>, String>(
  (ref, id) => ref.watch(sellRepositoryProvider).request(id),
);

/// The photos and video the seller submitted: one card, photos first, tap to enlarge / zoom / play.
class SellSubmissionMedia extends ConsumerWidget {
  const SellSubmissionMedia({required this.requestId, super.key});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(_submissionProvider(requestId)).when(
          loading: () => const Padding(
              padding: EdgeInsets.symmetric(vertical: 28),
              child: Center(child: CircularProgressIndicator())),
          error: (error, stackTrace) => Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: TextButton(
                  onPressed: () =>
                      ref.invalidate(_submissionProvider(requestId)),
                  child: const Text(
                      'Could not load your photos and video. Try again'))),
          data: (data) {
            final items = <GalleryItem>[];
            for (final m in (data['media'] as List? ?? const [])
                .whereType<Map>()
                .where((m) => m['stage'] == 'CUSTOMER_SUBMISSION')) {
              final url = ApiConstants.resolveMediaUrl(m['url'] as String?);
              if (url == null) continue;
              items.add(GalleryItem(url, isVideo: m['mediaType'] == 'VIDEO'));
            }
            items.sort(
                (a, b) => (a.isVideo ? 1 : 0).compareTo(b.isVideo ? 1 : 0));
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: MediaSection(
                title: 'Your phone photos and video',
                items: items,
                accent: ReturnColors.indigo,
                ink: ReturnColors.ink,
                muted: ReturnColors.muted,
                softBg: ReturnColors.indigoSoft,
                emptyText: 'No photos or video were added.',
              ),
            );
          },
        );
  }
}

/// Face-to-face deals: the buyer's payment proof (UPI only) and the selfie of both people with the phone.
class SellDealProof extends ConsumerWidget {
  const SellDealProof({required this.requestId, super.key});
  final String requestId;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return ref.watch(_submissionProvider(requestId)).maybeWhen(
          data: (data) {
            final items = <GalleryItem>[];
            for (final stage in const ['HANDOVER_SELFIE', 'PAYMENT_PROOF']) {
              for (final m in (data['media'] as List? ?? const [])
                  .whereType<Map>()
                  .where((m) => m['stage'] == stage)) {
                final url = ApiConstants.resolveMediaUrl(m['url'] as String?);
                if (url != null) items.add(GalleryItem(url));
              }
            }
            if (items.isEmpty) return const SizedBox.shrink();
            return Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: MediaSection(
                title: 'Selfie and payment proof',
                items: items,
                accent: ReturnColors.indigo,
                ink: ReturnColors.ink,
                muted: ReturnColors.muted,
                softBg: ReturnColors.indigoSoft,
                emptyText: '',
              ),
            );
          },
          orElse: () => const SizedBox.shrink(),
        );
  }
}
