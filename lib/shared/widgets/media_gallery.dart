import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:video_player/video_player.dart';

/// One photo or video of a sell request (already resolved to a full URL).
class GalleryItem {
  const GalleryItem(this.url, {this.isVideo = false});
  final String url;
  final bool isVideo;
}

/// "Photos and video" card: a big first photo, a thumbnail row, tap anything to open the full-screen
/// viewer (pinch / double-tap zoom for photos, a real player for videos).
/// Identical file lives in both Flutter apps; only the colours are passed in.
class MediaSection extends StatelessWidget {
  const MediaSection({
    super.key,
    required this.title,
    required this.items,
    required this.accent,
    required this.ink,
    required this.muted,
    required this.softBg,
    this.emptyText = 'No photos or video were added.',
  });

  final String title;
  final List<GalleryItem> items;
  final Color accent;
  final Color ink;
  final Color muted;
  final Color softBg;
  final String emptyText;

  @override
  Widget build(BuildContext context) {
    final photos = items.where((e) => !e.isVideo).length;
    final videos = items.length - photos;
    final summary = [
      if (photos > 0) '$photos photo${photos == 1 ? '' : 's'}',
      if (videos > 0) '$videos video${videos == 1 ? '' : 's'}',
    ].join(' · ');
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE6E9F2)),
        boxShadow: const [
          BoxShadow(
              color: Color(0x0F101840), blurRadius: 14, offset: Offset(0, 4))
        ],
      ),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 34,
            height: 34,
            decoration: BoxDecoration(
                color: softBg, borderRadius: BorderRadius.circular(11)),
            child: Icon(Icons.photo_library_rounded, size: 18, color: accent),
          ),
          const SizedBox(width: 10),
          Expanded(
            child:
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title,
                  style: TextStyle(
                      fontSize: 15.5, fontWeight: FontWeight.w800, color: ink)),
              if (summary.isNotEmpty)
                Text(summary, style: TextStyle(fontSize: 12, color: muted)),
            ]),
          ),
          if (items.isNotEmpty)
            Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(Icons.zoom_in_rounded, size: 16, color: muted),
              const SizedBox(width: 3),
              Text('Tap to enlarge',
                  style: TextStyle(fontSize: 11.5, color: muted)),
            ]),
        ]),
        const SizedBox(height: 12),
        if (items.isEmpty)
          Container(
            height: 90,
            alignment: Alignment.center,
            decoration: BoxDecoration(
                color: softBg, borderRadius: BorderRadius.circular(14)),
            child: Text(emptyText, style: TextStyle(color: muted)),
          )
        else ...[
          _Tile(
            item: items.first,
            height: 210,
            accent: accent,
            onTap: () => MediaViewer.open(context, items: items),
          ),
          if (items.length > 1) ...[
            const SizedBox(height: 8),
            SizedBox(
              height: 72,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: items.length - 1,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (_, i) => SizedBox(
                  width: 72,
                  child: _Tile(
                    item: items[i + 1],
                    height: 72,
                    radius: 12,
                    small: true,
                    accent: accent,
                    onTap: () => MediaViewer.open(context,
                        items: items, initialIndex: i + 1),
                  ),
                ),
              ),
            ),
          ],
        ],
      ]),
    );
  }
}

class _Tile extends StatelessWidget {
  const _Tile({
    required this.item,
    required this.height,
    required this.accent,
    required this.onTap,
    this.radius = 16,
    this.small = false,
  });
  final GalleryItem item;
  final double height;
  final double radius;
  final bool small;
  final Color accent;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(radius),
        child: SizedBox(
          height: height,
          width: double.infinity,
          child: Stack(fit: StackFit.expand, children: [
            if (item.isVideo)
              Container(
                color: const Color(0xFF141B3A),
                child: small
                    ? null
                    : const Align(
                        alignment: Alignment.bottomLeft,
                        child: Padding(
                          padding: EdgeInsets.all(12),
                          child: Text('Video',
                              style: TextStyle(
                                  color: Colors.white70,
                                  fontWeight: FontWeight.w700)),
                        )),
              )
            else
              CachedNetworkImage(
                imageUrl: item.url,
                fit: BoxFit.cover,
                fadeInDuration: const Duration(milliseconds: 120),
                placeholder: (_, __) =>
                    Container(color: const Color(0xFFF0F2F8)),
                errorWidget: (_, __, ___) => Container(
                  color: const Color(0xFFF0F2F8),
                  child: const Icon(Icons.broken_image_outlined,
                      color: Color(0xFF9AA3BC)),
                ),
              ),
            if (item.isVideo)
              Center(
                child: Container(
                  width: small ? 30 : 56,
                  height: small ? 30 : 56,
                  decoration: const BoxDecoration(
                      color: Colors.white, shape: BoxShape.circle),
                  child: Icon(Icons.play_arrow_rounded,
                      color: accent, size: small ? 20 : 34),
                ),
              ),
          ]),
        ),
      ),
    );
  }
}

/// Full-screen viewer for photos and videos: swipe between items, pinch / double-tap to zoom photos,
/// play / pause / seek videos.
class MediaViewer extends StatefulWidget {
  const MediaViewer({super.key, required this.items, this.initialIndex = 0});
  final List<GalleryItem> items;
  final int initialIndex;

  static Future<void> open(BuildContext context,
      {required List<GalleryItem> items, int initialIndex = 0}) {
    if (items.isEmpty) return Future<void>.value();
    return Navigator.of(context, rootNavigator: true).push<void>(
      PageRouteBuilder<void>(
        opaque: false,
        barrierColor: Colors.black,
        transitionDuration: const Duration(milliseconds: 220),
        reverseTransitionDuration: const Duration(milliseconds: 180),
        pageBuilder: (_, __, ___) => MediaViewer(
            items: items,
            initialIndex: initialIndex.clamp(0, items.length - 1)),
        transitionsBuilder: (_, a, __, child) =>
            FadeTransition(opacity: a, child: child),
      ),
    );
  }

  @override
  State<MediaViewer> createState() => _MediaViewerState();
}

class _MediaViewerState extends State<MediaViewer> {
  late final PageController _pc =
      PageController(initialPage: widget.initialIndex);
  late int _index = widget.initialIndex;
  bool _zoomed = false;

  @override
  void dispose() {
    _pc.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: Scaffold(
        backgroundColor: Colors.black,
        body: Stack(children: [
          PageView.builder(
            controller: _pc,
            physics: _zoomed
                ? const NeverScrollableScrollPhysics()
                : const BouncingScrollPhysics(),
            itemCount: widget.items.length,
            onPageChanged: (i) => setState(() {
              _index = i;
              _zoomed = false;
            }),
            itemBuilder: (_, i) {
              final it = widget.items[i];
              return it.isVideo
                  ? _VideoPage(url: it.url)
                  : _ZoomPage(
                      url: it.url,
                      onZoomChanged: (z) {
                        if (z != _zoomed && i == _index) {
                          setState(() => _zoomed = z);
                        }
                      });
            },
          ),
          Positioned(
            top: top + 8,
            right: 12,
            child: Material(
              color: Colors.white24,
              shape: const CircleBorder(),
              child: IconButton(
                tooltip: 'Close',
                icon: const Icon(Icons.close_rounded, color: Colors.white),
                onPressed: () => Navigator.of(context).maybePop(),
              ),
            ),
          ),
          if (widget.items.length > 1)
            Positioned(
              top: top + 18,
              left: 0,
              right: 0,
              child: Center(
                child: Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
                  decoration: BoxDecoration(
                      color: Colors.white24,
                      borderRadius: BorderRadius.circular(16)),
                  child: Text('${_index + 1} / ${widget.items.length}',
                      style: const TextStyle(
                          color: Colors.white,
                          fontSize: 13,
                          fontWeight: FontWeight.w600)),
                ),
              ),
            ),
        ]),
      ),
    );
  }
}

class _ZoomPage extends StatefulWidget {
  const _ZoomPage({required this.url, required this.onZoomChanged});
  final String url;
  final ValueChanged<bool> onZoomChanged;

  @override
  State<_ZoomPage> createState() => _ZoomPageState();
}

class _ZoomPageState extends State<_ZoomPage> {
  final _tc = TransformationController();
  Offset _tapAt = Offset.zero;

  @override
  void initState() {
    super.initState();
    _tc.addListener(
        () => widget.onZoomChanged(_tc.value.getMaxScaleOnAxis() > 1.02));
  }

  @override
  void dispose() {
    _tc.dispose();
    super.dispose();
  }

  void _toggle() {
    if (_tc.value.getMaxScaleOnAxis() > 1.02) {
      _tc.value = Matrix4.identity();
    } else {
      const s = 2.6;
      _tc.value = Matrix4.identity()
        ..translateByDouble(-_tapAt.dx * (s - 1), -_tapAt.dy * (s - 1), 0, 1)
        ..scaleByDouble(s, s, 1, 1);
    }
  }

  @override
  Widget build(BuildContext context) => GestureDetector(
        behavior: HitTestBehavior.opaque,
        onDoubleTapDown: (d) => _tapAt = d.localPosition,
        onDoubleTap: _toggle,
        child: InteractiveViewer(
          transformationController: _tc,
          minScale: 1,
          maxScale: 5,
          child: Center(
            child: CachedNetworkImage(
              imageUrl: widget.url,
              fit: BoxFit.contain,
              width: double.infinity,
              height: double.infinity,
              filterQuality: FilterQuality.high,
              placeholder: (_, __) => const Center(
                  child: SizedBox(
                      width: 28,
                      height: 28,
                      child: CircularProgressIndicator(
                          strokeWidth: 2.4, color: Colors.white70))),
              errorWidget: (_, __, ___) => const Center(
                  child: Icon(Icons.broken_image_outlined,
                      color: Colors.white54, size: 48)),
            ),
          ),
        ),
      );
}

class _VideoPage extends StatefulWidget {
  const _VideoPage({required this.url});
  final String url;

  @override
  State<_VideoPage> createState() => _VideoPageState();
}

class _VideoPageState extends State<_VideoPage> {
  late final VideoPlayerController _c;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _c = VideoPlayerController.networkUrl(Uri.parse(widget.url));
    _c.addListener(() {
      if (mounted) setState(() {});
    });
    _c.initialize().then((_) {
      if (!mounted) return;
      _c.play();
      setState(() {});
    }).catchError((Object _) {
      if (mounted) setState(() => _failed = true);
    });
  }

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  String _fmt(Duration d) {
    final m = d.inMinutes.remainder(60).toString().padLeft(2, '0');
    final s = d.inSeconds.remainder(60).toString().padLeft(2, '0');
    return '$m:$s';
  }

  @override
  Widget build(BuildContext context) {
    if (_failed || _c.value.hasError) {
      return const Center(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
        Icon(Icons.videocam_off_rounded, color: Colors.white54, size: 48),
        SizedBox(height: 8),
        Text('Could not play this video',
            style: TextStyle(color: Colors.white70)),
      ]));
    }
    if (!_c.value.isInitialized) {
      return const Center(
          child: CircularProgressIndicator(color: Colors.white70));
    }
    final v = _c.value;
    final bottom = MediaQuery.paddingOf(context).bottom;
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: () => v.isPlaying ? _c.pause() : _c.play(),
      child: Stack(alignment: Alignment.center, children: [
        Center(
          child: AspectRatio(
              aspectRatio: v.aspectRatio == 0 ? 16 / 9 : v.aspectRatio,
              child: VideoPlayer(_c)),
        ),
        if (!v.isPlaying)
          Container(
            width: 68,
            height: 68,
            decoration: const BoxDecoration(
                color: Colors.black54, shape: BoxShape.circle),
            child: const Icon(Icons.play_arrow_rounded,
                color: Colors.white, size: 44),
          ),
        Positioned(
          left: 16,
          right: 16,
          bottom: bottom + 20,
          child: Row(children: [
            Text(_fmt(v.position),
                style: const TextStyle(color: Colors.white, fontSize: 12)),
            Expanded(
              child: VideoProgressIndicator(_c,
                  allowScrubbing: true,
                  padding:
                      const EdgeInsets.symmetric(horizontal: 12, vertical: 14),
                  colors: const VideoProgressColors(
                      playedColor: Colors.white,
                      bufferedColor: Colors.white30,
                      backgroundColor: Colors.white12)),
            ),
            Text(_fmt(v.duration),
                style: const TextStyle(color: Colors.white, fontSize: 12)),
          ]),
        ),
      ]),
    );
  }
}
