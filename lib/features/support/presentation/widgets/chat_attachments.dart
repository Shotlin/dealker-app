import 'dart:typed_data';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:phosphoricons_flutter/phosphoricons_flutter.dart';
import 'package:url_launcher/url_launcher.dart';

import 'package:dealker_app/core/theme/app_colors.dart';
import 'package:dealker_app/core/utils/app_toast.dart';
import 'package:dealker_app/features/refund_requests/data/return_chat_repository.dart';

const int kMaxChatAttachments = 5;

/// Opens the system picker for a photo or a file. Returns null when cancelled.
Future<List<PlatformFile>?> pickChatFiles({required bool photo}) async {
  final FilePickerResult? r = await FilePicker.platform.pickFiles(
    type: photo ? FileType.image : FileType.custom,
    allowedExtensions: photo
        ? null
        : <String>[
            'pdf',
            'doc',
            'docx',
            'png',
            'jpg',
            'jpeg',
            'webp'
          ],
    allowMultiple: true,
    withData: false,
  );
  return r?.files;
}

typedef ChatUploader = Future<ChatAttachment> Function({
  required String name,
  required bool isImage,
  String? path,
  Uint8List? bytes,
  int? size,
});

bool _looksLikeImage(String n) {
  final String l = n.toLowerCase();
  return l.endsWith('.png') ||
      l.endsWith('.jpg') ||
      l.endsWith('.jpeg') ||
      l.endsWith('.webp');
}

/// The photos/files picked for the message being written: picks, uploads, and holds them until sent.
/// Shared by every chat (sale, repair, auction, return, support) so they all behave the same.
class ChatDrafts extends ChangeNotifier {
  ChatDrafts(this._upload);

  final ChatUploader _upload;
  final List<ChatAttachment> items = <ChatAttachment>[];
  bool uploading = false;

  bool get canAdd => !uploading && items.length < kMaxChatAttachments;
  bool get isEmpty => items.isEmpty;

  Future<void> pick(BuildContext context, {required bool photo}) async {
    if (!canAdd) return;
    final List<PlatformFile>? files = await pickChatFiles(photo: photo);
    if (files == null || files.isEmpty) return;
    uploading = true;
    notifyListeners();
    try {
      for (final PlatformFile f in files) {
        if (items.length >= kMaxChatAttachments) {
          if (context.mounted) {
            AppToast.show(
                context, 'You can attach up to $kMaxChatAttachments files.');
          }
          break;
        }
        try {
          items.add(await _upload(
            name: f.name,
            isImage: photo || _looksLikeImage(f.name),
            path: f.path,
            bytes: f.bytes,
            size: f.size,
          ));
        } catch (e) {
          if (context.mounted) {
            AppToast.show(
                context, '${f.name}: ${ReturnChatRepository.errorMessage(e)}');
          }
        }
      }
    } finally {
      uploading = false;
      notifyListeners();
    }
  }

  void removeAt(int i) {
    items.removeAt(i);
    notifyListeners();
  }

  /// The attachments to send; call [clear] once the send succeeded.
  List<ChatAttachment> snapshot() => List<ChatAttachment>.of(items);

  void clear() {
    items.clear();
    notifyListeners();
  }
}

/// Photo + file buttons that sit in the chat input.
class AttachButtons extends StatelessWidget {
  const AttachButtons(
      {required this.onPhoto,
      required this.onFile,
      this.enabled = true,
      super.key});

  final VoidCallback onPhoto;
  final VoidCallback onFile;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    Widget btn(String tip, IconData icon, VoidCallback f) => IconButton(
          tooltip: tip,
          visualDensity: VisualDensity.compact,
          constraints: BoxConstraints.tightFor(width: 36.w, height: 40.w),
          padding: EdgeInsets.zero,
          onPressed: enabled ? f : null,
          icon: PhosphorIcon(icon,
              size: 22.sp,
              color:
                  enabled ? AppColors.textSecondary : AppColors.textTertiary),
        );
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      btn('Attach photo', PhosphorIcons.image, onPhoto),
      btn('Attach file', PhosphorIcons.paperclip, onFile),
    ]);
  }
}

/// The attachments chosen for the message being written.
class DraftChips extends StatelessWidget {
  const DraftChips(
      {required this.drafts,
      required this.uploading,
      required this.onRemove,
      super.key});

  final List<ChatAttachment> drafts;
  final bool uploading;
  final void Function(int index) onRemove;

  @override
  Widget build(BuildContext context) {
    if (drafts.isEmpty && !uploading) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 6.h),
      child: Align(
        alignment: Alignment.centerLeft,
        child: Wrap(spacing: 6.w, runSpacing: 6.h, children: <Widget>[
          for (int i = 0; i < drafts.length; i++)
            InputChip(
              key: ValueKey<String>('draft-${drafts[i].url}'),
              avatar: PhosphorIcon(
                  drafts[i].isImage
                      ? PhosphorIcons.image
                      : PhosphorIcons.fileText,
                  size: 16.sp),
              label: ConstrainedBox(
                constraints: BoxConstraints(maxWidth: 140.w),
                child: Text(drafts[i].name,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12.sp)),
              ),
              onDeleted: () => onRemove(i),
            ),
          if (uploading)
            SizedBox(
                width: 18.w,
                height: 18.w,
                child: const CircularProgressIndicator(strokeWidth: 2)),
        ]),
      ),
    );
  }
}

/// Photos (as thumbnails) and files (as chips) inside a message bubble.
class BubbleAttachments extends StatelessWidget {
  const BubbleAttachments(
      {required this.items, required this.onDark, super.key});

  final List<ChatAttachment> items;
  final bool onDark;

  @override
  Widget build(BuildContext context) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: 4.h),
      child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            for (final ChatAttachment a in items)
              Padding(
                padding: EdgeInsets.only(bottom: 4.h),
                child: InkWell(
                  onTap: () => launchUrl(Uri.parse(a.url),
                      mode: LaunchMode.externalApplication),
                  child: a.isImage
                      ? ClipRRect(
                          borderRadius: BorderRadius.circular(8.r),
                          child: Image.network(a.url,
                              width: 180.w,
                              fit: BoxFit.cover,
                              errorBuilder: (_, __, ___) => _fileRow(a)),
                        )
                      : _fileRow(a),
                ),
              ),
          ]),
    );
  }

  Widget _fileRow(ChatAttachment a) {
    final Color c = onDark ? Colors.white : AppColors.textPrimary;
    return Row(mainAxisSize: MainAxisSize.min, children: <Widget>[
      PhosphorIcon(PhosphorIcons.fileText, size: 18.sp, color: c),
      SizedBox(width: 6.w),
      Flexible(
        child: Text(a.name,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
                fontSize: 12.5.sp,
                color: c,
                decoration: TextDecoration.underline)),
      ),
    ]);
  }
}
