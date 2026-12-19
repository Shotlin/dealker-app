// Video picking (with the 2-minute rule) and the shared progress card.
// The same file lives in the customer and vendor apps; change both together.
import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:video_player/video_player.dart';

import 'video_upload.dart';

const Color _accent = Color(0xFF2448D8);
const Color _good = Color(0xFF168A4A);
const Color _bad = Color(0xFFD13438);

/// Bottom sheet: record or choose. Null when dismissed.
Future<ImageSource?> chooseVideoSource(BuildContext context) =>
    showModalBottomSheet<ImageSource>(
      context: context,
      builder: (BuildContext c) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            ListTile(
                leading: const Icon(Icons.videocam),
                title: const Text('Record video'),
                subtitle: const Text('Up to 2 minutes'),
                onTap: () => Navigator.pop(c, ImageSource.camera)),
            ListTile(
                leading: const Icon(Icons.video_library),
                title: const Text('Choose video'),
                subtitle: const Text('Up to 2 minutes'),
                onTap: () => Navigator.pop(c, ImageSource.gallery)),
          ],
        ),
      ),
    );

/// The one way to pick a video. Refuses anything longer than 2 minutes with a
/// warning and returns null. Permission errors are thrown to the caller.
Future<XFile?> pickCheckedVideo(
  BuildContext context,
  VideoCompressor compressor,
  ImageSource source,
) async {
  final XFile? file = await ImagePicker()
      .pickVideo(source: source, maxDuration: kMaxVideoLength);
  if (file == null) return null;
  final Duration? length = await compressor.duration(file);
  if (length == null || !videoTooLong(length)) return file;
  if (context.mounted) {
    await showDialog<void>(
      context: context,
      builder: (BuildContext c) => AlertDialog(
        title: const Text('Video is too long'),
        content: Text('${videoTooLongMessage(length)} '
            'Trim it or record a shorter one.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(c), child: const Text('OK')),
        ],
      ),
    );
  }
  return null;
}

/// Preview, progress bar for both stages, retry / replace / remove.
class VideoProgressCard extends StatelessWidget {
  const VideoProgressCard({
    required this.task,
    this.onReplace,
    this.onRemove,
    super.key,
  });

  final VideoUploadTask task;
  final VoidCallback? onReplace;
  final VoidCallback? onRemove;

  @override
  Widget build(BuildContext context) => ListenableBuilder(
        listenable: task,
        builder: (BuildContext context, _) {
          if (task.phase == VideoPhase.empty) return const SizedBox.shrink();
          final bool done = task.phase == VideoPhase.uploaded;
          final bool failed = task.phase == VideoPhase.failed;
          final Color tone = done
              ? _good
              : failed
                  ? _bad
                  : _accent;
          return Container(
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: tone, width: done ? 1.8 : 1.2),
            ),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Row(
                  children: <Widget>[
                    _preview(context),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: <Widget>[
                          Text(
                            done
                                ? 'Video uploaded'
                                : failed
                                    ? 'Upload failed'
                                    : task.phase == VideoPhase.compressing
                                        ? 'Compressing video'
                                        : 'Uploading video',
                            style: TextStyle(
                                fontSize: 14,
                                fontWeight: FontWeight.w700,
                                color: tone),
                          ),
                          const SizedBox(height: 6),
                          if (task.busy) ...<Widget>[
                            LinearProgressIndicator(
                              value: task.percent / 100,
                              minHeight: 7,
                              borderRadius: BorderRadius.circular(8),
                              color: _accent,
                              backgroundColor: const Color(0xFFE6EBFB),
                            ),
                            const SizedBox(height: 4),
                            Text('${task.percent}% · Keep this screen open',
                                style: const TextStyle(fontSize: 11.5)),
                          ] else
                            Text(
                                failed
                                    ? task.error!
                                    : 'Tap the preview to play it.',
                                style: const TextStyle(fontSize: 11.5)),
                        ],
                      ),
                    ),
                  ],
                ),
                Wrap(
                  spacing: 4,
                  children: <Widget>[
                    if (failed)
                      TextButton.icon(
                          onPressed: task.retry,
                          icon: const Icon(Icons.refresh_rounded),
                          label: const Text('Retry')),
                    if (!task.busy && onReplace != null)
                      TextButton.icon(
                          onPressed: onReplace,
                          icon: const Icon(Icons.swap_horiz_rounded),
                          label: const Text('Replace')),
                    if (onRemove != null)
                      TextButton.icon(
                          onPressed: onRemove,
                          icon: const Icon(Icons.delete_outline_rounded),
                          label: const Text('Remove')),
                  ],
                ),
              ],
            ),
          );
        },
      );

  Widget _preview(BuildContext context) {
    final String? thumb = task.thumbnailPath;
    return InkWell(
      onTap: kIsWeb || task.file == null
          ? null
          : () => showDialog<void>(
                context: context,
                builder: (_) => _VideoDialog(task.file!.path),
              ),
      child: ClipRRect(
        borderRadius: BorderRadius.circular(12),
        child: SizedBox(
          width: 76,
          height: 76,
          child: Stack(
            fit: StackFit.expand,
            children: <Widget>[
              const ColoredBox(color: Colors.black87),
              if (thumb != null)
                Image.file(File(thumb),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => const SizedBox.shrink()),
              const Icon(Icons.play_circle_fill_rounded,
                  color: Colors.white, size: 30),
            ],
          ),
        ),
      ),
    );
  }
}

class _VideoDialog extends StatefulWidget {
  const _VideoDialog(this.path);
  final String path;

  @override
  State<_VideoDialog> createState() => _VideoDialogState();
}

class _VideoDialogState extends State<_VideoDialog> {
  late final VideoPlayerController _c =
      VideoPlayerController.file(File(widget.path));
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _c.initialize().then((_) {
      if (!mounted) return;
      setState(() {});
      _c
        ..setLooping(true)
        ..play();
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Dialog(
        backgroundColor: Colors.black,
        child: GestureDetector(
          onTap: () => _c.value.isPlaying ? _c.pause() : _c.play(),
          child: _c.value.isInitialized
              ? AspectRatio(
                  aspectRatio: _c.value.aspectRatio, child: VideoPlayer(_c))
              : SizedBox(
                  height: 220,
                  child: Center(
                      child: _failed
                          ? const Text('Cannot play this video',
                              style: TextStyle(color: Colors.white))
                          : const CircularProgressIndicator()),
                ),
        ),
      );
}
