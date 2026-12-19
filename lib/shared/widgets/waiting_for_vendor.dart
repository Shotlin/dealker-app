import 'package:flutter/material.dart';

/// The one page a customer sees after accepting an offer, until the chosen shop or buyer has confirmed
/// (paid its Dealkr lead fee). Nothing can be booked, chatted or located from here — only waiting.
/// Cancel stays as a quiet way out so nobody is stuck if the other side never answers.
class WaitingForVendorPage extends StatefulWidget {
  const WaitingForVendorPage({
    super.key,
    required this.repair,
    required this.onRefresh,
    required this.onBack,
    required this.onCancel,
    this.code,
  });

  /// Repair ("technician") or sale ("buyer").
  final bool repair;
  final String? code;
  final VoidCallback onRefresh;
  final VoidCallback onBack;

  /// Cancels the request. Returns an error message to show, or null when done.
  final Future<String?> Function() onCancel;

  @override
  State<WaitingForVendorPage> createState() => _WaitingForVendorPageState();
}

class _WaitingForVendorPageState extends State<WaitingForVendorPage> {
  bool _busy = false;

  Future<void> _cancel() async {
    final bool? yes = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        title: const Text('Cancel this request?'),
        content: const Text('The offer you accepted will be dropped.'),
        actions: <Widget>[
          TextButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: const Text('Keep waiting')),
          TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: const Text('Cancel request')),
        ],
      ),
    );
    if (yes != true || !mounted) return;
    setState(() => _busy = true);
    final String? error = await widget.onCancel();
    if (!mounted) return;
    setState(() => _busy = false);
    if (error != null) {
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text(error)));
    }
  }

  @override
  Widget build(BuildContext context) {
    final String who = widget.repair ? 'technician' : 'buyer';
    return Scaffold(
      backgroundColor: const Color(0xFFF6F8FE),
      appBar: AppBar(
        backgroundColor: const Color(0xFFF6F8FE),
        surfaceTintColor: Colors.transparent,
        leading: IconButton(
            icon: const Icon(Icons.arrow_back_rounded),
            onPressed: widget.onBack),
        title: Text(widget.code ?? 'Please wait'),
      ),
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: () async => widget.onRefresh(),
          child: LayoutBuilder(
            builder: (BuildContext context, BoxConstraints box) =>
                SingleChildScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              child: ConstrainedBox(
                constraints: BoxConstraints(minHeight: box.maxHeight),
                child: Padding(
                  padding: const EdgeInsets.all(28),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: <Widget>[
                      Container(
                        width: 108,
                        height: 108,
                        decoration: const BoxDecoration(
                            color: Color(0xFFE8EDFF), shape: BoxShape.circle),
                        child: const Icon(Icons.hourglass_top_rounded,
                            size: 52, color: Color(0xFF2257D6)),
                      ),
                      const SizedBox(height: 24),
                      const Text('Offer accepted. Please wait',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                              fontSize: 22,
                              fontWeight: FontWeight.w800,
                              color: Color(0xFF101840))),
                      const SizedBox(height: 10),
                      Text(
                        'Your $who will connect with you in a few minutes to a few hours. '
                        'We will notify you, and then you can continue.',
                        textAlign: TextAlign.center,
                        style: const TextStyle(
                            fontSize: 15,
                            height: 1.5,
                            color: Color(0xFF5B6478)),
                      ),
                      const SizedBox(height: 40),
                      TextButton(
                        onPressed: _busy ? null : _cancel,
                        child: Text(_busy ? 'Cancelling…' : 'Cancel request',
                            style: const TextStyle(color: Color(0xFF8A93A8))),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
