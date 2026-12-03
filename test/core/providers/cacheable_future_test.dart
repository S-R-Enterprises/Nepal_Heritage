import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_heritage/core/providers/cacheable_future.dart';

void main() {
  test('keeps a successful value after its listener is removed', () async {
    var loads = 0;
    final provider = FutureProvider.autoDispose<int>((ref) {
      return cacheOnSuccess(ref, () async {
        loads++;
        return loads;
      });
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    final subscription = container.listen(provider, (_, _) {});
    expect(await container.read(provider.future), 1);
    subscription.close();

    // Let auto-dispose run; keepAlive means the value must survive.
    await Future<void>.delayed(Duration.zero);

    expect(await container.read(provider.future), 1);
    expect(loads, 1);
  });

  test('keeps a value warmed by read without a listener', () async {
    var loads = 0;
    final provider = FutureProvider.autoDispose<int>((ref) {
      return cacheOnSuccess(ref, () async {
        loads++;
        return loads;
      });
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await container.read(provider.future);
    await container.pump();

    expect(await container.read(provider.future), 1);
    expect(loads, 1);
  });

  test('does not cache a failed result', () async {
    var loads = 0;
    final provider = FutureProvider.autoDispose<int>(retry: (_, _) => null, (
      ref,
    ) {
      return cacheOnSuccess(ref, () async {
        loads++;
        if (loads == 1) throw StateError('offline');
        return loads;
      });
    });
    final container = ProviderContainer();
    addTearDown(container.dispose);

    await expectLater(container.read(provider.future), throwsStateError);
    await container.pump();
    expect(await container.read(provider.future), 2);
    expect(loads, 2);
  });
}
