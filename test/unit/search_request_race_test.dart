import 'dart:async';

import 'package:dartz/dartz.dart';
import 'package:dealker_app/core/errors/failure.dart';
import 'package:dealker_app/features/search/domain/entities/search_result_entity.dart';
import 'package:dealker_app/features/search/domain/repositories/search_repository.dart';
import 'package:dealker_app/features/search/presentation/providers/search_provider.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

class DelayedSearchRepository implements SearchRepository {
  final calls = <Completer<Either<Failure, SearchResultEntity>>>[];
  @override
  Future<Either<Failure, SearchResultEntity>> searchProducts(
      {required String query, int page = 1, int limit = 20}) {
    final completer = Completer<Either<Failure, SearchResultEntity>>();
    calls.add(completer);
    return completer.future;
  }

  @override
  Future<void> clearHistory() async {}
  @override
  Future<void> deleteHistory(String query) async {}
  @override
  List<String> getHistory() => [];
  @override
  Future<void> saveHistory(String query) async {}
}

void main() {
  test('older response cannot replace a newer search for the same query',
      () async {
    final repo = DelayedSearchRepository();
    final container = ProviderContainer(
        overrides: [searchRepositoryProvider.overrideWithValue(repo)]);
    addTearDown(container.dispose);
    final subscription =
        container.listen(searchProvider, (_, __) {}, fireImmediately: true);
    addTearDown(subscription.close);
    final notifier = container.read(searchProvider.notifier);
    notifier.searchNow('phone');
    notifier.searchNow('case');
    notifier.searchNow('phone');
    expect(repo.calls, hasLength(3));
    repo.calls[2].complete(const Right(SearchResultEntity(total: 22)));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(searchProvider).asData?.value.total, 22);
    repo.calls[0].complete(const Right(SearchResultEntity(total: 7)));
    await Future<void>.delayed(Duration.zero);
    expect(container.read(searchProvider).asData?.value.total, 22);
    repo.calls[1].complete(const Right(SearchResultEntity(total: 10)));
  });
}
