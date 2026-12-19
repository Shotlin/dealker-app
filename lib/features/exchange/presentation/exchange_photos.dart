import 'package:dealker_app/core/media/video_upload.dart';
import 'package:dealker_app/core/media/video_upload_card.dart';
import 'dart:async';
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:image_picker/image_picker.dart';

import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/core/utils/app_toast.dart';

/// The three photos every trade-in needs (the delivery person later checks the device against them).
const List<(String, String)> kExchangePhotoSlots = <(String, String)>[
  ('front', 'Front'),
  ('back', 'Back'),
  ('screen', 'Screen on'),
];

/// Photos (3 required) and an optional short video of the old device. Pure UI: the parent owns the files.
class ExchangePhotoPicker extends StatefulWidget {
  const ExchangePhotoPicker({
    required this.photos,
    required this.video,
    required this.compressor,
    required this.onPhoto,
    super.key,
  });

  final Map<String, XFile> photos;
  final VideoUploadTask video;
  final VideoCompressor compressor;
  final void Function(String slot, XFile file) onPhoto;

  @override
  State<ExchangePhotoPicker> createState() => _ExchangePhotoPickerState();
}

class _ExchangePhotoPickerState extends State<ExchangePhotoPicker> {
  final Map<String, Uint8List> _bytes = <String, Uint8List>{};

  Future<ImageSource?> _source() => showModalBottomSheet<ImageSource>(
        context: context,
        builder: (BuildContext c) => SafeArea(
          child: Wrap(
            children: <Widget>[
              ListTile(
                leading: const Icon(Icons.photo_camera_rounded),
                title: const Text('Camera'),
                onTap: () => Navigator.pop(c, ImageSource.camera),
              ),
              ListTile(
                leading: const Icon(Icons.photo_library_rounded),
                title: const Text('Gallery'),
                onTap: () => Navigator.pop(c, ImageSource.gallery),
              ),
            ],
          ),
        ),
      );

  Future<void> _pickPhoto(String slot) async {
    final ImageSource? src = await _source();
    if (src == null) return;
    try {
      final XFile? f = await ImagePicker().pickImage(source: src, imageQuality: 82, maxWidth: 1800);
      if (f == null || !mounted) return;
      _bytes[slot] = await f.readAsBytes();
      widget.onPhoto(slot, f);
    } catch (_) {
      if (mounted) AppToast.show(context, 'Could not open the ${src == ImageSource.camera ? 'camera' : 'gallery'}');
    }
  }

  Future<void> _pickVideo() async {
    final ImageSource? src = await chooseVideoSource(context);
    if (src == null || !mounted) return;
    try {
      final XFile? f = await pickCheckedVideo(context, widget.compressor, src);
      if (f != null && mounted) unawaited(widget.video.select(f));
    } catch (_) {
      if (mounted) AppToast.show(context, 'Could not select a video');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            for (final (String, String) s in kExchangePhotoSlots) ...<Widget>[
              Expanded(
                child: _Slot(
                  label: s.$2,
                  bytes: widget.photos.containsKey(s.$1) ? _bytes[s.$1] : null,
                  filled: widget.photos.containsKey(s.$1),
                  onTap: () => _pickPhoto(s.$1),
                ),
              ),
              if (s.$1 != kExchangePhotoSlots.last.$1) SizedBox(width: 10.w),
            ],
          ],
        ),
        SizedBox(height: 10.h),
        ListenableBuilder(
          listenable: widget.video,
          builder: (BuildContext context, _) => widget.video.phase ==
                  VideoPhase.empty
              ? OutlinedButton.icon(
                  onPressed: _pickVideo,
                  icon: const Icon(Icons.videocam_rounded),
                  label: const Text('Add a video (optional, up to 2 minutes)'),
                )
              : VideoProgressCard(
                  task: widget.video,
                  onReplace: _pickVideo,
                  onRemove: widget.video.remove,
                ),
        ),
      ],
    );
  }
}

class _Slot extends StatelessWidget {
  const _Slot({required this.label, required this.filled, required this.onTap, this.bytes});
  final String label;
  final bool filled;
  final Uint8List? bytes;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(14.r),
      child: AspectRatio(
        aspectRatio: 0.82,
        child: Container(
          clipBehavior: Clip.antiAlias,
          decoration: BoxDecoration(
            color: RT.field,
            borderRadius: BorderRadius.circular(14.r),
            border: Border.all(color: filled ? RT.green : RT.border, width: filled ? 1.6 : 1),
          ),
          child: filled && bytes != null
              ? Stack(
                  fit: StackFit.expand,
                  children: <Widget>[
                    Image.memory(bytes!, fit: BoxFit.cover),
                    Positioned(
                      left: 0,
                      right: 0,
                      bottom: 0,
                      child: Container(
                        color: Colors.black54,
                        padding: EdgeInsets.symmetric(vertical: 4.h),
                        child: Text(label, textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 11.sp, fontWeight: FontWeight.w700)),
                      ),
                    ),
                  ],
                )
              : Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: <Widget>[
                    Icon(Icons.add_a_photo_rounded, color: RT.blue, size: 24.sp),
                    SizedBox(height: 6.h),
                    Text(label, style: TextStyle(fontFamily: RT.body, fontSize: 12.sp, fontWeight: FontWeight.w700, color: RT.ink)),
                  ],
                ),
        ),
      ),
    );
  }
}
