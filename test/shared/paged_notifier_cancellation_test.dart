import 'dart:async';

import 'package:dio/dio.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:siakad_mobile/shared/application/paged_notifier.dart';
import 'package:siakad_mobile/shared/data/paged_state.dart';
import 'package:siakad_mobile/shared/models/page_meta.dart';

class _TestNotifier extends PagedNotifier<int> {
  Completer<PagedResult<int>>? firstCompleter;
  int fetchCalls = 0;

  @override
  Future<PagedResult<int>> fetchPage(int page, {CancelToken? cancelToken}) {
    fetchCalls++;
    if (fetchCalls == 1 && firstCompleter != null) {
      return firstCompleter!.future;
    }
    return Future.value(
      PagedResult<int>(
        items: [page],
        meta: PageMeta(currentPage: page, perPage: 15, lastPage: 1, total: 1),
      ),
    );
  }
}

final _provider =
    NotifierProvider.autoDispose<_TestNotifier, PagedState<int>>(
  _TestNotifier.new,
);

void main() {
  test('refresh cancels in-flight request and latest result wins', () async {
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final sub = container.listen(_provider, (_, _) {});
    addTearDown(sub.close);
    await Future<void>.delayed(Duration.zero);
    await Future<void>.delayed(Duration.zero);

    final notifier = container.read(_provider.notifier);
    notifier.firstCompleter = Completer<PagedResult<int>>();

    // Trigger first refresh (will hang on completer)
    final first = notifier.refresh();
    await Future<void>.delayed(Duration.zero);

    // Trigger second refresh; should cancel/replace first
    final second = notifier.refresh();
    await Future<void>.delayed(const Duration(milliseconds: 50));

    // Complete stale first (if still awaited) - should not win
    if (!notifier.firstCompleter!.isCompleted) {
      notifier.firstCompleter!.complete(
        PagedResult<int>(
          items: [999],
          meta: PageMeta(currentPage: 1, perPage: 15, lastPage: 1, total: 1),
        ),
      );
    }
    await first;
    await second;
    await Future<void>.delayed(const Duration(milliseconds: 20));

    final state = container.read(_provider);
    expect(state.error, isNull);
    expect(state.items, isNot(contains(999)));
  });
}
