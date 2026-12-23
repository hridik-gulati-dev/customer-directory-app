import 'package:customer_directory/data/local/customer_cache.dart';
import 'package:customer_directory/data/models/customer.dart';
import 'package:customer_directory/data/repositories/customer_repository.dart';

Customer buildCustomer({
  int id = 1,
  String firstName = 'Ada',
  String lastName = 'Lovelace',
  String email = 'ada@example.com',
  String phone = '+1 555 0100',
  String company = 'Analytical Engines',
  String title = 'Engineer',
}) {
  return Customer(
    id: id,
    firstName: firstName,
    lastName: lastName,
    email: email,
    phone: phone,
    imageUrl: '',
    company: Company(name: company, department: 'Engineering', title: title),
    address: const Address(
      street: '12 St James Square',
      city: 'London',
      state: 'England',
      postalCode: 'SW1Y 4JH',
      country: 'United Kingdom',
    ),
  );
}

/// In-memory repository used by widget and bloc tests.
class FakeCustomerRepository implements CustomerRepository {
  FakeCustomerRepository({List<Customer>? customers, this.failWith, this.cached})
      : customers = customers ?? const [];

  List<Customer> customers;
  Object? failWith;
  List<Customer>? cached;

  int getCustomersCalls = 0;
  int searchCalls = 0;
  int getCustomerCalls = 0;
  String lastQuery = '';

  @override
  Future<PagedCustomers> getCustomers({required int skip, int limit = 20}) async {
    getCustomersCalls++;
    final failure = failWith;
    if (failure != null) throw failure;
    return PagedCustomers(
      customers: customers,
      total: customers.length,
      skip: skip,
      limit: limit,
    );
  }

  @override
  Future<PagedCustomers> searchCustomers({
    required String query,
    required int skip,
    int limit = 20,
  }) async {
    searchCalls++;
    lastQuery = query;
    final failure = failWith;
    if (failure != null) throw failure;
    final matches = customers
        .where((c) => c.fullName.toLowerCase().contains(query.toLowerCase()))
        .toList();
    return PagedCustomers(customers: matches, total: matches.length, skip: skip, limit: limit);
  }

  @override
  Future<Customer> getCustomer(int id) async {
    getCustomerCalls++;
    final failure = failWith;
    if (failure != null) throw failure;
    return customers.firstWhere((c) => c.id == id);
  }

  @override
  Future<CachedCustomers?> readCachedCustomers() async {
    final list = cached;
    if (list == null) return null;
    return CachedCustomers(customers: list, savedAt: DateTime(2026, 12, 23));
  }

  @override
  Future<void> cacheCustomers(List<Customer> customers) async {
    cached = customers;
  }
}
