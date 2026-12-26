import 'package:material_ui/material_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:dealker_app/core/utils/server_error.dart';
import 'package:dealker_app/features/repair/presentation/widgets/repair_ui.dart';
import 'package:dealker_app/features/repair/repair_models.dart';
import 'package:dealker_app/features/repair/repair_providers.dart';
import 'package:dealker_app/core/theme/repair_tokens.dart';
import 'package:dealker_app/features/repair/repair_recheck.dart';
import 'package:dealker_app/core/constants/api_constants.dart';
import 'package:video_player/video_player.dart';

/// The shop found new problems at the quality check. Nothing is repaired or charged until the customer approves.
class RepairRecheckView extends ConsumerStatefulWidget {
  const RepairRecheckView({required this.request, super.key});

  final RepairRequest request;

  @override
  ConsumerState<RepairRecheckView> createState() => _RepairRecheckViewState();
}

class _RepairRecheckViewState extends ConsumerState<RepairRecheckView> {
  bool _busy = false;
  String? _error;

  /// Problems the requester unticked. Everything starts ticked.
  final Set<String> _skipped = <String>{};

  List<RecheckLine> get _chosen => <RecheckLine>[
        for (final RecheckLine l in widget.request.recheck!.lines)
          if (!_skipped.contains(l.extra)) l,
      ];

  Future<void> _answer(String choice) async {
    final bool approve = choice == 'APPROVE';
    final Recheck c = widget.request.recheck!;
    final List<RecheckLine> chosen = _chosen;
    final bool partial = chosen.length < c.lines.length;
    final num total = c.previousTotal + c.extraFor(chosen);
    final bool? sure = await showDialog<bool>(
      context: context,
      builder: (BuildContext d) => AlertDialog(
        title: Text(approve ? 'Approve new repairs?' : 'Decline new repairs?'),
        content: Text(
          approve
              ? '${partial ? '${chosen.length} of ${c.lines.length} problems will be repaired. ' : ''}Your total becomes ${rupees(total.toDouble())}.'
              : 'Only your original repair is completed and delivered. These problems will not be fixed.',
        ),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.pop(d, false),
            child: const Text('Back'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(d, true),
            child: Text(approve ? 'Approve' : 'Decline'),
          ),
        ],
      ),
    );
    if (sure != true || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await ref
          .read(repairApiProvider)
          .answerRecheck(
            widget.request.id,
            c.id,
            choice,
            lines: approve && partial
                ? <String>[for (final RecheckLine l in chosen) l.extra]
                : null,
          );
      if (!mounted) return;
      ref
        ..invalidate(repairRequestProvider(widget.request.id))
        ..invalidate(repairTrackingProvider(widget.request.id))
        ..invalidate(repairMineProvider);
    } catch (e) {
      if (mounted) setState(() => _error = ServerError.from(e).message);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Widget _money(String label, num value, {bool strong = false}) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Row(
          children: <Widget>[
            Expanded(child: Text(label, style: rtBody(14, color: RT.grey))),
            Text(rupees(value.toDouble()), style: rtHead(strong ? 18 : 14.5)),
          ],
        ),
      );

  @override
  Widget build(BuildContext context) {
    final RepairRequest r = widget.request;
    final Recheck c = r.recheck!;
    final List<RecheckLine> chosen = _chosen;
    final bool partial = chosen.length < c.lines.length;
    final num extra = partial ? c.extraFor(chosen) : c.extraTotal;
    final num total = partial ? c.previousTotal + extra : c.newTotal;
    return RepairShell(
      title: 'New problems found',
      step: RepairStep.repair,
      onBack: () => context.canPop() ? context.pop() : context.go('/repair'),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(RT.gutter, 14, RT.gutter, 24),
        children: <Widget>[
          const RBand(
            'The shop checked your phone again and found more problems. Tick the ones you want repaired.',
            kind: BandKind.warn,
          ),
          const SizedBox(height: RT.gap),
          RCard(
            child: Row(
              children: <Widget>[
                RDeviceThumb(r.device, size: 62),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(
                        r.devices.length > 1
                            ? '${r.devices.length} devices · ${c.lines.length} new problems'
                            : r.deviceName,
                        style: rtHead(16.5),
                      ),
                      Text(r.code, style: rtBody(13, color: RT.muted)),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: RT.gap),
          for (final (String title, List<RecheckLine> lines)
              in groupByDevice(r.devices, c.lines)) ...<Widget>[
            RCard(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  if (title.isNotEmpty) ...<Widget>[
                    Row(
                      children: <Widget>[
                        Expanded(child: Text(title, style: rtHead(15.5))),
                        Text(
                          rupees(
                            lines.fold<double>(
                              0,
                              (double a, RecheckLine l) =>
                                  a +
                                  (_skipped.contains(l.extra)
                                      ? 0
                                      : l.price.toDouble()),
                            ),
                          ),
                          style: rtHead(15.5),
                        ),
                      ],
                    ),
                    const Divider(height: 22, color: RT.border),
                  ],
                  for (final (int i, RecheckLine l)
                      in lines.indexed) ...<Widget>[
                    if (i > 0) const Divider(height: 22, color: RT.border),
                    Row(
                      children: <Widget>[
                        Checkbox(
                          key: ValueKey<String>('pick-${l.extra}'),
                          value: !_skipped.contains(l.extra),
                          onChanged: _busy
                              ? null
                              : (bool? on) => setState(
                                    () => on ?? false
                                        ? _skipped.remove(l.extra)
                                        : _skipped.add(l.extra),
                                  ),
                        ),
                        Image.asset(l.asset, width: 40, height: 40),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: <Widget>[
                              Text(l.label, style: rtHead(15)),
                              if (l.note != null)
                                Text(l.note!, style: rtBody(13, h: 1.3)),
                              if (l.mediaId != null &&
                                  r.mediaUrls[l.mediaId] != null)
                                Padding(
                                  padding: const EdgeInsets.only(top: 6),
                                  child: GestureDetector(
                                    key: ValueKey<String>('video-${l.extra}'),
                                    onTap: () => showDialog<void>(
                                      context: context,
                                      builder: (_) => _ProblemVideo(
                                          _videoUrl(r.mediaUrls[l.mediaId]!)),
                                    ),
                                    child: Row(
                                      mainAxisSize: MainAxisSize.min,
                                      children: <Widget>[
                                        const Icon(Icons.play_circle_fill,
                                            color: RT.blue, size: 22),
                                        const SizedBox(width: 6),
                                        Text('Watch video',
                                            style: rtBody(13,
                                                color: RT.blue,
                                                w: FontWeight.w700)),
                                      ],
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                        const SizedBox(width: 8),
                        Text(rupees(l.price.toDouble()), style: rtHead(15)),
                      ],
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(height: RT.gap),
          ],
          RCard(
            child: Column(
              children: <Widget>[
                _money('Current total', c.previousTotal),
                _money('Ticked problems incl. GST', extra),
                const Divider(height: 18, color: RT.border),
                _money('Total if you approve', total, strong: true),
                if (r.money.courierCharge > 0)
                  _money('Pickup & delivery', r.money.courierCharge),
                _money('Paid so far', r.money.amountPaid),
                _money(
                  'Left to pay if you approve',
                  total + r.money.courierCharge - r.money.amountPaid,
                ),
              ],
            ),
          ),
          if (_error != null) ...<Widget>[
            const SizedBox(height: RT.gap),
            RBand(_error!, kind: BandKind.danger),
          ],
        ],
      ),
      bottom: Row(
        children: <Widget>[
          Expanded(
            child: RButton(
              label: 'Decline all',
              outline: true,
              danger: true,
              height: RT.buttonHeight,
              onTap: _busy ? null : () => _answer('DECLINE'),
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            flex: 2,
            child: RButton(
              label: partial
                  ? 'Approve ${chosen.length} of ${c.lines.length}'
                  : 'Approve',
              loading: _busy,
              onTap: _busy || chosen.isEmpty ? null : () => _answer('APPROVE'),
            ),
          ),
        ],
      ),
    );
  }
}

/// New problems under the phone they belong to. One device: a single group without a title.
List<(String, List<RecheckLine>)> groupByDevice(
  List<RepairDevice> devices,
  List<RecheckLine> lines,
) {
  if (devices.length < 2) return <(String, List<RecheckLine>)>[('', lines)];
  final List<(String, List<RecheckLine>)> out =
      <(String, List<RecheckLine>)>[];
  for (final (int n, RepairDevice d) in devices.indexed) {
    final List<RecheckLine> own = <RecheckLine>[
      for (final RecheckLine l in lines)
        if (l.itemId == d.id) l,
    ];
    if (own.isEmpty) continue;
    final String imei = d.imei ?? '';
    final String tail =
        imei.length > 4 ? imei.substring(imei.length - 4) : imei;
    out.add(('${n + 1}. ${d.name}${tail.isEmpty ? '' : ' · $tail'}', own));
  }
  return out;
}


String _videoUrl(String u) =>
    u.startsWith('http') ? u : '${Uri.parse(ApiConstants.baseUrl).origin}$u';

/// Plays the shop's problem video in a dialog.
class _ProblemVideo extends StatefulWidget {
  const _ProblemVideo(this.url);
  final String url;

  @override
  State<_ProblemVideo> createState() => _ProblemVideoState();
}

class _ProblemVideoState extends State<_ProblemVideo> {
  late final VideoPlayerController _c =
      VideoPlayerController.networkUrl(Uri.parse(widget.url));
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
        insetPadding: const EdgeInsets.all(16),
        child: Stack(
          alignment: Alignment.topRight,
          children: <Widget>[
            AspectRatio(
              aspectRatio: _c.value.isInitialized ? _c.value.aspectRatio : 9 / 16,
              child: _failed
                  ? const Center(
                      child: Text('Could not play this video',
                          style: TextStyle(color: Colors.white)))
                  : _c.value.isInitialized
                      ? GestureDetector(
                          onTap: () => setState(() => _c.value.isPlaying
                              ? _c.pause()
                              : _c.play()),
                          child: VideoPlayer(_c))
                      : const Center(child: CircularProgressIndicator()),
            ),
            IconButton(
              icon: const Icon(Icons.close, color: Colors.white),
              onPressed: () => Navigator.pop(context),
            ),
          ],
        ),
      );
}
