import 'package:flutter/gestures.dart';
import 'package:flutter/material.dart';

import 'package:dealker_app/core/theme/web_tokens.dart';
import 'package:dealker_app/shared/widgets/wide_storefront_scope.dart';

/// Navigation chrome for a wide browser viewport. The route content keeps its
/// own scrolling and state; the shell only supplies browser navigation.
class WebStorefrontShell extends StatelessWidget {
  const WebStorefrontShell({
    required this.child,
    required this.selectedIndex,
    required this.onSelect,
    required this.onSearch,
    required this.onCart,
    required this.onNavigate,
    this.topBar,
    this.cartCount = 0,
    this.signedIn = false,
    super.key,
  });

  final Widget child;
  final Widget? topBar;
  final int selectedIndex;
  final ValueChanged<int> onSelect;
  final ValueChanged<String> onSearch;
  final VoidCallback onCart;
  final ValueChanged<String> onNavigate;

  /// Items in the server cart; the badge is hidden at zero.
  final int cartCount;
  final bool signedIn;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    final compact = width < 1000;
    final gutter = WebTokens.gutter(width);
    return Scaffold(
      backgroundColor: WebTokens.canvas,
      body: Column(
        children: [
          if (topBar != null) topBar!,
          Material(
            color: WebTokens.surface,
            child: SafeArea(
              bottom: false,
              child: Center(
                child: ConstrainedBox(
                  constraints:
                      const BoxConstraints(maxWidth: WebTokens.maxContent),
                  child: Padding(
                    padding: EdgeInsets.symmetric(
                        horizontal: gutter, vertical: compact ? 10 : 14),
                    child: Row(
                      children: [
                        _Brand(compact: compact, onTap: () => onSelect(0)),
                        SizedBox(width: compact ? 12 : 32),
                        Expanded(child: _SearchBox(onSearch: onSearch)),
                        SizedBox(width: compact ? 8 : 24),
                        _HeaderAction(
                          tooltip: 'Wishlist',
                          label: 'Wishlist',
                          icon: Icons.favorite_border_rounded,
                          onPressed: () => onNavigate('/profile/wishlist'),
                        ),
                        _HeaderAction(
                          tooltip: signedIn ? 'Account' : 'Sign in',
                          icon: Icons.person_outline_rounded,
                          label: signedIn ? 'Account' : 'Sign in',
                          onPressed: () => onSelect(3),
                        ),
                        _HeaderAction(
                          tooltip: 'Cart',
                          icon: Icons.shopping_bag_outlined,
                          label: 'Cart',
                          badge: cartCount,
                          onPressed: onCart,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
          Expanded(
            child: ScrollConfiguration(
              behavior: ScrollConfiguration.of(context).copyWith(
                dragDevices: {
                  ...ScrollConfiguration.of(context).dragDevices,
                  PointerDeviceKind.mouse,
                },
              ),
              child: WideStorefrontScope(child: child),
            ),
          ),
        ],
      ),
    );
  }
}

class _Brand extends StatelessWidget {
  const _Brand({required this.compact, required this.onTap});
  final bool compact;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: 'Dealkr home',
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Image.asset('assets/branding/dealkr-mark.png',
                  height: compact ? 34 : 40, fit: BoxFit.contain),
              const SizedBox(width: 8),
              Text('Dealkr',
                  style: TextStyle(
                    fontFamily: WebTokens.headingFont,
                    fontSize: compact ? 22 : 26,
                    fontWeight: FontWeight.w800,
                    letterSpacing: -0.8,
                    color: WebTokens.navy,
                  )),
            ],
          ),
        ),
      );
}

class _HeaderAction extends StatelessWidget {
  const _HeaderAction({
    required this.tooltip,
    required this.icon,
    required this.onPressed,
    this.label,
    this.badge = 0,
  });

  final String tooltip;
  final IconData icon;
  final String? label;
  final int badge;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final glyph = Stack(
      clipBehavior: Clip.none,
      children: [
        Icon(icon, size: 24, color: WebTokens.navy),
        if (badge > 0)
          Positioned(
            right: -8,
            top: -6,
            child: Container(
              constraints: const BoxConstraints(minWidth: 18, minHeight: 18),
              padding: const EdgeInsets.symmetric(horizontal: 4),
              decoration: BoxDecoration(
                color: WebTokens.yellow,
                borderRadius: BorderRadius.circular(9),
                border: Border.all(color: WebTokens.surface, width: 2),
              ),
              alignment: Alignment.center,
              child: Text(badge > 99 ? '99+' : '$badge',
                  style: const TextStyle(
                      fontSize: 10,
                      height: 1.2,
                      fontWeight: FontWeight.w800,
                      color: WebTokens.navy)),
            ),
          ),
      ],
    );
    return Tooltip(
      message: tooltip,
      child: InkWell(
        borderRadius: BorderRadius.circular(WebTokens.radiusControl),
        onTap: onPressed,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              glyph,
              if (label != null) ...[
                const SizedBox(height: 3),
                Text(label!,
                    style: const TextStyle(
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        color: WebTokens.ink)),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

class _SearchBox extends StatefulWidget {
  const _SearchBox({required this.onSearch});
  final ValueChanged<String> onSearch;

  @override
  State<_SearchBox> createState() => _SearchBoxState();
}

class _SearchBoxState extends State<_SearchBox> {
  final controller = TextEditingController();

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: TextField(
          controller: controller,
          textInputAction: TextInputAction.search,
          onSubmitted: widget.onSearch,
          style: const TextStyle(fontSize: 14, color: WebTokens.ink),
          decoration: InputDecoration(
            hintText: 'Search for products',
            hintStyle: const TextStyle(color: WebTokens.muted),
            prefixIcon:
                const Icon(Icons.search_rounded, color: WebTokens.muted),
            suffixIcon: Padding(
              padding: const EdgeInsets.all(5),
              child: Tooltip(
                message: 'Search',
                child: Material(
                  color: WebTokens.navy,
                  borderRadius: BorderRadius.circular(10),
                  child: InkWell(
                    borderRadius: BorderRadius.circular(10),
                    onTap: () => widget.onSearch(controller.text),
                    child: const Padding(
                      padding: EdgeInsets.symmetric(horizontal: 16),
                      child: Icon(Icons.arrow_forward_rounded,
                          size: 20, color: Colors.white),
                    ),
                  ),
                ),
              ),
            ),
            filled: true,
            fillColor: WebTokens.canvas,
            isDense: true,
            contentPadding: const EdgeInsets.symmetric(vertical: 14),
            enabledBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(WebTokens.radiusControl),
              borderSide: const BorderSide(color: WebTokens.border),
            ),
            focusedBorder: OutlineInputBorder(
              borderRadius: BorderRadius.circular(WebTokens.radiusControl),
              borderSide: const BorderSide(color: WebTokens.navy, width: 1.5),
            ),
          ),
        ),
      );
}
