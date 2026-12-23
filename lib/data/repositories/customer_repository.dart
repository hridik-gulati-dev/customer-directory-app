import '../local/customer_cache.dart';
import '../models/customer.dart';

/// The only surface the presentation layer knows about.
abstract interface class CustomerRepository {
  Future<PagedCustomers> getCustomers({required int skip, int limit});

  Future<PagedCustomers> searchCustomers({
    required String query,
    required int skip,
    int limit,
  });

  Future<Customer> getCustomer(int id);

  Future<CachedCustomers?> readCachedCustomers();

  Future<void> cacheCustomers(List<Customer> customers);
}
