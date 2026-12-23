import '../../core/api/dummy_json_api.dart';
import '../local/customer_cache.dart';
import '../models/customer.dart';
import 'customer_repository.dart';

/// Combines the remote API with the local cache. Any failure that reaches the
/// caller is an [ApiException] so the UI can distinguish "no connection" from
/// "nothing matched".
class ApiCustomerRepository implements CustomerRepository {
  ApiCustomerRepository({required DummyJsonApi api, required CustomerCache cache})
      : _api = api,
        _cache = cache;

  final DummyJsonApi _api;
  final CustomerCache _cache;

  @override
  Future<PagedCustomers> getCustomers({required int skip, int limit = 20}) async {
    final json = await _api.getJson('/users', query: {
      'limit': '$limit',
      'skip': '$skip',
    });
    final page = PagedCustomers.fromJson(json);
    if (skip == 0 && page.customers.isNotEmpty) {
      // Best effort: a cache write must never break a successful load.
      await _cache.save(page.customers);
    }
    return page;
  }

  @override
  Future<PagedCustomers> searchCustomers({
    required String query,
    required int skip,
    int limit = 20,
  }) async {
    final json = await _api.getJson('/users/search', query: {
      'q': query,
      'limit': '$limit',
      'skip': '$skip',
    });
    return PagedCustomers.fromJson(json);
  }

  @override
  Future<Customer> getCustomer(int id) async {
    final json = await _api.getJson('/users/$id');
    return Customer.fromJson(json);
  }

  @override
  Future<CachedCustomers?> readCachedCustomers() => _cache.read();

  @override
  Future<void> cacheCustomers(List<Customer> customers) => _cache.save(customers);
}
