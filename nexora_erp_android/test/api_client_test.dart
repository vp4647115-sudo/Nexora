import 'package:dio/dio.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nexora_erp/core/network/nexora_api_client.dart';
import 'package:nexora_erp/core/storage/secure_session_storage.dart';

class MockSecureStorage extends Mock implements SecureSessionStorage {}

class MockDio extends Mock implements Dio {}

void main() {
  late MockSecureStorage storage;
  late MockDio dio;
  late NexoraApiClient client;

  setUp(() {
    storage = MockSecureStorage();
    dio = MockDio();
    client = NexoraApiClient(storage: storage, dio: dio);
    when(() => storage.getApiBaseUrl())
        .thenAnswer((_) async => 'https://example.test');
    when(() => storage.getSessionToken()).thenAnswer((_) async => null);
    when(() => storage.setSessionToken(any())).thenAnswer((_) async {});
  });

  test(
    'postAction login extracts nxsession cookie and stores it securely',
    () async {
      final token = List.filled(64, 'a').join();
      when(
        () => dio.post<dynamic>(
          any(),
          data: any(named: 'data'),
          options: any(named: 'options'),
        ),
      ).thenAnswer(
        (_) async => Response(
          requestOptions: RequestOptions(path: '/api/data'),
          statusCode: 200,
          data: true,
          headers: Headers.fromMap({
            'set-cookie': ['nxsession=$token; HttpOnly; Path=/'],
          }),
        ),
      );

      final res = await client.postAction('login', {
        'id': 'DEN1',
        'password': 'secret',
      });
      expect(res, isTrue);
      verify(() => storage.setSessionToken(token)).called(1);
    },
  );

  test('fetchWorkspace throws NexoraApiException on 401/403', () async {
    when(() => dio.get<dynamic>(any(), options: any(named: 'options')))
        .thenAnswer(
          (_) async => Response(
            requestOptions: RequestOptions(path: '/api/data'),
            statusCode: 403,
            data: {'error': 'Please sign in again.'},
          ),
        );

    expect(() => client.fetchWorkspace(), throwsA(isA<NexoraApiException>()));
  });
}
