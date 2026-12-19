import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'package:dealker_app/core/di/providers.dart';
import 'package:dealker_app/features/auth/presentation/providers/auth_notifier.dart';
import 'package:dealker_app/features/profile/data/account_deletion_repository.dart';
import 'package:dealker_app/features/profile/presentation/providers/profile_provider.dart';

final accountDeletionRepositoryProvider = Provider<AccountDeletionRepository>(
  (ref) => AccountDeletionRepository(ref.watch(dioClientProvider)),
);

final accountDeletionSignOutProvider = Provider<Future<void> Function()>(
  (ref) => () async {
    await ref.read(authNotifierProvider.notifier).signOutAfterDeletion();
    ref
      ..invalidate(profileProvider)
      ..invalidate(userStatsProvider);
  },
);
