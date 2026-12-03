import 'package:flutter_riverpod/flutter_riverpod.dart';

/// Runs [load] and keeps a successful result alive after the last listener
/// leaves, so returning to a tab shows data immediately instead of a spinner.
///
/// A failed result stays disposable: the next visit refetches instead of
/// trapping the user in a stale error state.
Future<T> cacheOnSuccess<T>(Ref ref, Future<T> Function() load) async {
  final link = ref.keepAlive();
  try {
    return await load();
  } catch (error, stack) {
    link.close();
    Error.throwWithStackTrace(error, stack);
  }
}
