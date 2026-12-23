import 'dart:convert';

import 'package:customer_directory/core/api/dummy_json_api.dart';
import 'package:customer_directory/data/local/customer_cache.dart';
import 'package:customer_directory/data/models/customer.dart';
import 'package:customer_directory/data/repositories/api_customer_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

class _RecordingCache implements CustomerCache {
  List<Customer>? saved;
  CachedCustomers? stored;

  @override
  Future<void> save(List<Customer> customers) async => saved = customers;

  @override
  Future<CachedCustomers?> read() async => stored;
}

Map<String, dynamic> _user(int id, String firstName) => {
      'id': id,
      'firstName': firstName,
      'lastName': 'Tester',
      'email': '$firstName@example.com',
      'phone': '555-$id',
      'image': '',
      'company': {'name': 'Acme', 'department': 'Eng', 'title': 'Developer'},
      'address': {'address': '1 Main St', 'city': 'Delhi', 'state': 'DL', 'postalCode': '110001', 'country': 'India'},
    };

void main() {
  test('getCustomers requests the right page and parses the response', () async {
    late Uri requested;
    final client = MockClient((request) async {
      requested = request.url;
      return http.Response(
        jsonEncode({'users': [_user(1, 'Ada'), _user(2, 'Alan')], 'total': 208, 'skip': 20, 'limit': 20}),
        200,
        headers: {'content-type': 'application/json'},
      );
    });
    final cache = _RecordingCache();
    final repository = ApiCustomerRepository(
      api: DummyJsonApi(client: client),
      cache: cache,
    );

    final page = await repository.getCustomers(skip: 20, limit: 20);

    expect(requested.host, 'dummyjson.com');
    expect(requested.path, '/users');
    expect(requested.queryParameters, {'limit': '20', 'skip': '20'});
    expect(page.customers.map((c) => c.fullName), ['Ada Tester', 'Alan Tester']);
    expect(page.total, 208);
    expect(page.hasMore, isTrue);
    expect(cache.saved, isNull, reason: 'only the first page is cached');
  });

  test('the first page is written to the offline cache', () async {
    final client = MockClient((request) async => http.Response(
          jsonEncode({'users': [_user(1, 'Ada')], 'total': 1, 'skip': 0, 'limit': 20}),
          200,
        ));
    final cache = _RecordingCache();
    final repository = ApiCustomerRepository(api: DummyJsonApi(client: client), cache: cache);

    await repository.getCustomers(skip: 0, limit: 20);

    expect(cache.saved, hasLength(1));
    expect(cache.saved!.single.fullName, 'Ada Tester');
  });

  test('searchCustomers calls the search endpoint with the query', () async {
    late Uri requested;
    final client = MockClient((request) async {
      requested = request.url;
      return http.Response(
        jsonEncode({'users': [_user(9, 'John')], 'total': 1, 'skip': 0, 'limit': 20}),
        200,
      );
    });
    final repository = ApiCustomerRepository(api: DummyJsonApi(client: client), cache: _RecordingCache());

    final page = await repository.searchCustomers(query: 'john', skip: 0);

    expect(requested.path, '/users/search');
    expect(requested.queryParameters['q'], 'john');
    expect(page.customers.single.firstName, 'John');
  });

  test('a server error becomes an ApiException that is not a network error', () async {
    final client = MockClient((request) async => http.Response('boom', 500));
    final repository = ApiCustomerRepository(api: DummyJsonApi(client: client), cache: _RecordingCache());

    await expectLater(
      repository.getCustomers(skip: 0),
      throwsA(isA<ApiException>()
          .having((e) => e.statusCode, 'statusCode', 500)
          .having((e) => e.isNetworkError, 'isNetworkError', isFalse)),
    );
  });

  test('a transport failure is reported as a network error', () async {
    final client = MockClient((request) async => throw http.ClientException('offline'));
    final repository = ApiCustomerRepository(api: DummyJsonApi(client: client), cache: _RecordingCache());

    await expectLater(
      repository.getCustomers(skip: 0),
      throwsA(isA<ApiException>().having((e) => e.isNetworkError, 'isNetworkError', isTrue)),
    );
  });
}
