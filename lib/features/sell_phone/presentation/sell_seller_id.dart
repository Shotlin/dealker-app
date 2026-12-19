import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/sell_phone/data/sell_repository.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_providers.dart';
import 'package:dealker_app/features/sell_phone/presentation/sell_ui.dart';

/// ID types the seller can choose (values the server accepts).
const List<(String, String)> kSellerIdTypes = <(String, String)>[
  ('AADHAAR', 'Aadhaar'),
  ('PAN', 'PAN card'),
  ('DRIVING_LICENCE', 'Driving licence'),
  ('VOTER_ID', 'Voter ID'),
  ('PASSPORT', 'Passport'),
  ('OTHER', 'Other'),
];

String sellerIdLabel(String? t) => kSellerIdTypes
    .firstWhere(((String, String) e) => e.$1 == t,
        orElse: () => ('', 'ID'))
    .$2;

/// The photos the seller adds before they can be paid.
enum SellerDoc { front, back, selfie, invoice }

/// Aadhaar needs both sides; every other ID needs only the front page.
bool sellerIdNeedsBack(String type) => type == 'AADHAAR';

/// Before the seller can be paid: the ID front (and back for Aadhaar), a live selfie taken with the camera and a
/// photo of the phone's bill / invoice. The buyer the deal was given to can see all of them.
class SellSellerIdCard extends ConsumerStatefulWidget {
  const SellSellerIdCard({
    required this.requestId,
    required this.submitted,
    required this.type,
    required this.onSaved,
    super.key,
  });
  final String requestId;
  final bool submitted;
  final String? type;
  final VoidCallback onSaved;

  @override
  ConsumerState<SellSellerIdCard> createState() => _SellSellerIdCardState();
}

class _SellSellerIdCardState extends ConsumerState<SellSellerIdCard> {
  String _type = 'AADHAAR';
  final Map<SellerDoc, XFile> _files = <SellerDoc, XFile>{};
  final Map<SellerDoc, Uint8List> _bytes = <SellerDoc, Uint8List>{};
  bool _busy = false;
  bool _editing = false;

  bool get _needsBack => sellerIdNeedsBack(_type);

  bool get _ready =>
      _files.containsKey(SellerDoc.front) &&
      (!_needsBack || _files.containsKey(SellerDoc.back)) &&
      _files.containsKey(SellerDoc.selfie) &&
      _files.containsKey(SellerDoc.invoice);

  Future<void> _pickFromSheet(SellerDoc doc) async {
    final ImageSource? source = await showModalBottomSheet<ImageSource>(
      context: context,
      showDragHandle: true,
      builder: (BuildContext ctx) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: <Widget>[
          ListTile(
              leading: const Icon(Icons.photo_camera_rounded),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(ctx, ImageSource.camera)),
          ListTile(
              leading: const Icon(Icons.photo_library_rounded),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(ctx, ImageSource.gallery)),
          const SizedBox(height: 8),
        ]),
      ),
    );
    if (source == null) return;
    await _pick(source, doc);
  }

  /// The selfie is live: camera only (front camera), never the gallery.
  Future<void> _pickSelfie() => _pick(ImageSource.camera, SellerDoc.selfie);

  Future<void> _pick(ImageSource source, SellerDoc doc) async {
    try {
      final XFile? f = await ImagePicker().pickImage(
        source: source,
        preferredCameraDevice:
            doc == SellerDoc.selfie ? CameraDevice.front : CameraDevice.rear,
        // Documents and bills must stay readable when the buyer zooms in.
        imageQuality: doc == SellerDoc.selfie ? 85 : 90,
        maxWidth: doc == SellerDoc.selfie ? 1600 : 2400,
      );
      if (f == null) return;
      final Uint8List bytes = await f.readAsBytes();
      if (!mounted) return;
      setState(() {
        _files[doc] = f;
        _bytes[doc] = bytes;
      });
    } catch (_) {
      if (mounted) {
        AppToast.show(
            context,
            source == ImageSource.camera
                ? 'Could not open the camera. Allow camera access and try again.'
                : 'Could not open your photos.');
      }
    }
  }

  Future<void> _submit() async {
    if (!_ready || _busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(sellRepositoryProvider).submitSellerId(
            widget.requestId,
            idType: _type,
            document: _files[SellerDoc.front]!,
            documentBack: _needsBack ? _files[SellerDoc.back] : null,
            selfie: _files[SellerDoc.selfie]!,
            invoice: _files[SellerDoc.invoice]!,
          );
      if (!mounted) return;
      AppToast.show(context, 'Documents sent');
      setState(() {
        _editing = false;
        _files.clear();
        _bytes.clear();
      });
      widget.onSaved();
    } catch (e) {
      if (mounted) AppToast.show(context, sellErrorMessage(e));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.submitted && !_editing) {
      return SellCard(
        tint: ReturnColors.greenSoft,
        border: ReturnColors.green.withValues(alpha: 0.3),
        child: Row(children: <Widget>[
          Icon(Icons.verified_user_rounded,
              color: ReturnColors.green, size: 26.sp),
          SizedBox(width: 12.w),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Documents added', style: sellHead(15)),
                Text(
                    '${sellerIdLabel(widget.type)}, selfie and phone bill · you can be paid now',
                    style: sellBody(12.5, color: ReturnColors.muted)),
              ],
            ),
          ),
          TextButton(
              onPressed: () => setState(() => _editing = true),
              child: const Text('Change')),
        ]),
      );
    }
    final String idName = sellerIdLabel(_type);
    int n = 1;
    String step(String t) => '${++n} · $t';
    return SellCard(
      border: ReturnColors.amber.withValues(alpha: 0.6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(children: <Widget>[
            Icon(Icons.badge_rounded, color: ReturnColors.indigo, size: 26.sp),
            SizedBox(width: 10.w),
            Expanded(
                child: Text('Add your documents to get paid',
                    style: sellHead(17))),
          ]),
          SizedBox(height: 6.h),
          Text(
            'The buyer can pay you only after you add your ID, a live selfie and the phone\'s bill. The buyer of this phone and the Dealkr team can see these photos to check the sale.',
            style: sellBody(13),
          ),
          SizedBox(height: 14.h),
          Text('1 · Which ID?', style: sellHead(14)),
          SizedBox(height: 8.h),
          Wrap(
            spacing: 8.w,
            runSpacing: 8.h,
            children: <Widget>[
              for (final (String v, String label) in kSellerIdTypes)
                SellChoice(
                  label: label,
                  selected: _type == v,
                  onTap: _busy ? null : () => setState(() => _type = v),
                ),
            ],
          ),
          if (_type == 'AADHAAR')
            Padding(
              padding: EdgeInsets.only(top: 6.h),
              child: Text(
                  'Tip: a masked Aadhaar (only the last 4 digits showing) is fine.',
                  style: sellBody(12, color: ReturnColors.muted)),
            ),
          SizedBox(height: 14.h),
          Text(step('Front of your $idName'), style: sellHead(14)),
          SizedBox(height: 8.h),
          _slot(
            bytes: _bytes[SellerDoc.front],
            icon: Icons.add_a_photo_rounded,
            label: 'Camera or gallery',
            onTap: _busy ? null : () => _pickFromSheet(SellerDoc.front),
          ),
          if (_needsBack) ...<Widget>[
            SizedBox(height: 14.h),
            Text(step('Back of your $idName'), style: sellHead(14)),
            SizedBox(height: 8.h),
            _slot(
              bytes: _bytes[SellerDoc.back],
              icon: Icons.flip_rounded,
              label: 'Camera or gallery',
              onTap: _busy ? null : () => _pickFromSheet(SellerDoc.back),
            ),
          ],
          SizedBox(height: 14.h),
          Text(step('Live selfie'), style: sellHead(14)),
          SizedBox(height: 2.h),
          Text('Taken now with your phone\'s front camera.',
              style: sellBody(12, color: ReturnColors.muted)),
          SizedBox(height: 8.h),
          _slot(
            bytes: _bytes[SellerDoc.selfie],
            icon: Icons.photo_camera_front_rounded,
            label: 'Open camera',
            onTap: _busy ? null : _pickSelfie,
          ),
          SizedBox(height: 14.h),
          Text(step('Phone bill / invoice'), style: sellHead(14)),
          SizedBox(height: 2.h),
          Text(
              'A photo of the purchase bill. Have a PDF? Take a screenshot of it.',
              style: sellBody(12, color: ReturnColors.muted)),
          SizedBox(height: 8.h),
          _slot(
            bytes: _bytes[SellerDoc.invoice],
            icon: Icons.receipt_long_rounded,
            label: 'Camera or gallery',
            onTap: _busy ? null : () => _pickFromSheet(SellerDoc.invoice),
          ),
          SizedBox(height: 16.h),
          SellButton(
            'Send documents',
            busy: _busy,
            onPressed: _ready ? _submit : null,
          ),
          if (widget.submitted)
            Center(
              child: TextButton(
                  onPressed:
                      _busy ? null : () => setState(() => _editing = false),
                  child: const Text('Cancel')),
            ),
        ],
      ),
    );
  }

  Widget _slot({
    required Uint8List? bytes,
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
  }) {
    if (bytes != null) {
      return Stack(children: <Widget>[
        ClipRRect(
          borderRadius: BorderRadius.circular(14.r),
          child: Image.memory(bytes,
              height: 170.h, width: double.infinity, fit: BoxFit.cover),
        ),
        Positioned(
          top: 8,
          right: 8,
          child: Material(
            color: Colors.black54,
            shape: const StadiumBorder(),
            child: InkWell(
              customBorder: const StadiumBorder(),
              onTap: onTap,
              child: const Padding(
                padding: EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                child: Text('Retake',
                    style: TextStyle(color: Colors.white, fontSize: 12.5)),
              ),
            ),
          ),
        ),
      ]);
    }
    return InkWell(
      borderRadius: BorderRadius.circular(14.r),
      onTap: onTap,
      child: Container(
        height: 92.h,
        width: double.infinity,
        decoration: BoxDecoration(
          color: ReturnColors.indigoSoft,
          borderRadius: BorderRadius.circular(14.r),
          border: Border.all(color: ReturnColors.indigoLine),
        ),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: <Widget>[
            Icon(icon, color: ReturnColors.indigo, size: 26.sp),
            SizedBox(height: 6.h),
            Text(label, style: sellHead(13.5, color: ReturnColors.indigo)),
          ],
        ),
      ),
    );
  }
}
