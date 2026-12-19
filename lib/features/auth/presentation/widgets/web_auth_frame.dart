import 'package:flutter/material.dart';

import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/widgets/loading/dealker_loading_button.dart';

/// The presentation shell for both web auth steps. The screens own the form
/// state and decide when to use this shell.
class WebAuthFrame extends StatelessWidget {
  const WebAuthFrame({
    required this.child,
    this.onSkip,
    super.key,
  });

  static bool applies(BuildContext context, bool isWeb) =>
      isWeb && MediaQuery.sizeOf(context).width >= 700;

  static bool isSplit(BuildContext context) =>
      MediaQuery.sizeOf(context).width >= 1000;

  static const String welcomeTitle = 'Welcome to Dealkr';
  static const String welcomeSubtitle =
      'Mobiles, electronics and more, delivered to your door.';
  static const String _mark = 'assets/branding/dealkr-mark.png';

  final Widget child;
  final VoidCallback? onSkip;

  @override
  Widget build(BuildContext context) {
    final split = isSplit(context);
    final form = _CenteredPanel(
      padding: EdgeInsets.all(split ? 48 : 24),
      child: Container(
        constraints: BoxConstraints(maxWidth: split ? 440 : 480),
        padding: split ? EdgeInsets.zero : const EdgeInsets.all(32),
        decoration: split
            ? null
            : BoxDecoration(
                color: WebTokens.surface,
                border: Border.all(color: WebTokens.border),
                borderRadius: BorderRadius.circular(WebTokens.radiusCard),
              ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            if (!split) ...<Widget>[
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: <Widget>[
                  Image.asset(_mark, width: 48, semanticLabel: 'Dealkr'),
                  if (onSkip != null)
                    WebAuthLink(label: 'Skip', onPressed: onSkip),
                ],
              ),
              const SizedBox(height: 24),
            ],
            child,
          ],
        ),
      ),
    );

    return Scaffold(
      backgroundColor: WebTokens.canvas,
      body: Row(
        children: <Widget>[
          if (split)
            const Expanded(
              flex: 55,
              child: _CenteredPanel(
                padding: EdgeInsets.all(64),
                child: _BrandPanel(),
              ),
            ),
          Expanded(
            flex: 45,
            child: ColoredBox(
              color: split ? WebTokens.surface : WebTokens.canvas,
              child: Column(
                children: <Widget>[
                  if (split && onSkip != null)
                    SizedBox(
                      height: 48,
                      child: Padding(
                        padding: const EdgeInsets.only(top: 12, right: 44),
                        child: Align(
                          alignment: Alignment.topRight,
                          child: WebAuthLink(label: 'Skip', onPressed: onSkip),
                        ),
                      ),
                    ),
                  Expanded(child: form),
                  if (split && onSkip != null) const SizedBox(height: 48),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  static TextStyle heading(double size) => TextStyle(
        fontFamily: WebTokens.headingFont,
        fontSize: size,
        fontWeight: FontWeight.w800,
        height: 1.2,
        color: WebTokens.navy,
      );

  static const TextStyle body = TextStyle(
    fontFamily: WebTokens.bodyFont,
    fontSize: 16,
    color: WebTokens.body,
    height: 1.45,
  );
}

class _CenteredPanel extends StatelessWidget {
  const _CenteredPanel({required this.padding, required this.child});

  final EdgeInsets padding;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) => SingleChildScrollView(
        child: ConstrainedBox(
          constraints: BoxConstraints(minHeight: constraints.maxHeight),
          child: Padding(
            padding: padding,
            child: Center(child: child),
          ),
        ),
      ),
    );
  }
}

class _BrandPanel extends StatelessWidget {
  const _BrandPanel();

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(maxWidth: 640),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Image.asset(
                WebAuthFrame._mark,
                width: 48,
                excludeFromSemantics: true,
              ),
              const SizedBox(width: 12),
              Text('Dealkr', style: WebAuthFrame.heading(32)),
            ],
          ),
          const SizedBox(height: 28),
          Semantics(
            header: true,
            child: Text(
              WebAuthFrame.welcomeTitle,
              style: WebAuthFrame.heading(44),
            ),
          ),
          const SizedBox(height: 8),
          const Text(WebAuthFrame.welcomeSubtitle, style: WebAuthFrame.body),
          const SizedBox(height: 24),
          ConstrainedBox(
            constraints: const BoxConstraints(maxHeight: 350),
            child: FittedBox(
              fit: BoxFit.contain,
              alignment: Alignment.centerLeft,
              child: SizedBox(
                width: 1080,
                height: 680,
                child: Stack(
                  // Use the artwork band of the portrait asset. The live
                  // wordmark above replaces the one baked into its top.
                  clipBehavior: Clip.hardEdge,
                  children: <Widget>[
                    Positioned(
                      top: -415,
                      child: Image.asset(
                        'assets/images/dealker-login-hero-illustration.png',
                        width: 1080,
                        height: 1920,
                        excludeFromSemantics: true,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 24),
          const Wrap(
            spacing: 20,
            runSpacing: 12,
            children: <Widget>[
              _TrustPoint(icon: 'shield', label: 'Genuine products'),
              _TrustPoint(icon: 'lock', label: 'Secure payments'),
              _TrustPoint(icon: 'parcel', label: 'Easy returns'),
            ],
          ),
        ],
      ),
    );
  }
}

class _TrustPoint extends StatelessWidget {
  const _TrustPoint({required this.icon, required this.label});

  final String icon;
  final String label;

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Image.asset(
          'assets/web/icons/$icon.png',
          width: 32,
          height: 32,
          excludeFromSemantics: true,
        ),
        const SizedBox(width: 6),
        Text(
          label,
          style: WebAuthFrame.body.copyWith(
            fontSize: 14,
            color: WebTokens.navy,
            fontWeight: FontWeight.w700,
          ),
        ),
      ],
    );
  }
}

class WebAuthLink extends StatelessWidget {
  const WebAuthLink({
    required this.label,
    required this.onPressed,
    super.key,
  });

  final String label;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return TextButton(
      onPressed: onPressed,
      style: TextButton.styleFrom(
        foregroundColor: WebTokens.navy,
        disabledForegroundColor: WebTokens.body,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        minimumSize: const Size(0, 24),
        tapTargetSize: MaterialTapTargetSize.shrinkWrap,
      ).copyWith(
        textStyle: WidgetStateProperty.resolveWith((states) {
          return WebAuthFrame.body.copyWith(
            fontSize: 14,
            fontWeight: FontWeight.w700,
            decoration: states.contains(WidgetState.hovered) ||
                    states.contains(WidgetState.focused)
                ? TextDecoration.underline
                : null,
          );
        }),
      ),
      child: Text(label),
    );
  }
}

class WebAuthButton extends StatelessWidget {
  const WebAuthButton({
    required this.label,
    required this.loadingLabel,
    required this.isLoading,
    required this.onPressed,
    super.key,
  });

  final String label;
  final String loadingLabel;
  final bool isLoading;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return ElevatedButton(
      onPressed: isLoading ? null : onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: WebTokens.navy,
        disabledBackgroundColor: WebTokens.navy.withValues(alpha: 0.5),
        foregroundColor: WebTokens.surface,
        disabledForegroundColor: WebTokens.surface,
        minimumSize: const Size.fromHeight(54),
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(WebTokens.radiusControl),
        ),
        textStyle: const TextStyle(
          fontFamily: WebTokens.bodyFont,
          fontSize: 16,
          fontWeight: FontWeight.w700,
        ),
      ),
      child: isLoading
          ? Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                const DealkerBounceDots(color: WebTokens.surface),
                const SizedBox(width: 12),
                Text(loadingLabel),
              ],
            )
          : Text(label),
    );
  }
}
