import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nepal_heritage/core/network/api_exception.dart';
import 'package:nepal_heritage/core/utils/formatters.dart';
import 'package:nepal_heritage/features/auth/auth_errors.dart';
import 'package:nepal_heritage/l10n/generated/app_localizations_en.dart';

void main() {
  final l10n = AppLocalizationsEn();

  group('network error messaging', () {
    test('a failed connection never claims the device is offline', () {
      final exception = ApiException.fromDio(
        DioException(
          requestOptions: RequestOptions(path: '/api/v1/sites'),
          type: DioExceptionType.connectionError,
        ),
      );

      final message = errorText(exception, l10n);
      final authMessage = authErrorMessage(exception, l10n);

      expect(exception.isNetwork, isTrue);
      expect(message, contains('Could not reach the server'));
      expect(message, isNot(contains('offline')));
      expect(authMessage, contains('Could not reach the server'));
      expect(authMessage, isNot(contains('offline')));
    });

    test(
      'a timeout also reports a server reachability problem, not offline',
      () {
        final exception = ApiException.fromDio(
          DioException(
            requestOptions: RequestOptions(path: '/api/v1/sites'),
            type: DioExceptionType.receiveTimeout,
          ),
        );

        final message = errorText(exception, l10n);

        expect(exception.code, 'TIMEOUT');
        expect(message, contains('Could not reach the server'));
        expect(message, isNot(contains('offline')));
      },
    );
  });
}
