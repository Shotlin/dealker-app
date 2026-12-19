import 'package:dealker_app/shared/widgets/web_store_bar.dart';
import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';

import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_state.dart';
import 'package:dealker_app/features/cart/presentation/providers/cart_provider.dart';
import 'package:dealker_app/routing/route_names.dart';
import 'package:dealker_app/shared/widgets/web_storefront_shell.dart';

/// Gives pages outside the branch navigator the same web navigation chrome.
class AdaptiveWebRoute extends ConsumerWidget {
  const AdaptiveWebRoute({required this.child, this.isWeb = kIsWeb, super.key});

  final Widget child;
  final bool isWeb;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!isWeb || MediaQuery.sizeOf(context).width < 700) return child;
    return WebStorefrontShell(
      topBar: WebStoreBar(
        onNavigate: (path) => context.push(path),
        onOrders: () => context.go(RouteNames.orders),
      ),
      selectedIndex: -1,
      cartCount: ref.watch(cartProvider).asData?.value.itemCount ?? 0,
      signedIn: ref.watch(authStateProvider) is AuthAuthenticated,
      onNavigate: (path) => context.push(path),
      onSelect: (index) {
        const paths = [
          RouteNames.home,
          RouteNames.orders,
          RouteNames.categories,
          RouteNames.profile
        ];
        context.go(paths[index]);
      },
      onSearch: (query) {
        final value = query.trim();
        final uri = Uri(
            path: RouteNames.search,
            queryParameters: value.isEmpty ? null : {'q': value});
        context.push(uri.toString());
      },
      onCart: () => context.push(RouteNames.cart),
      child: child,
    );
  }
}
