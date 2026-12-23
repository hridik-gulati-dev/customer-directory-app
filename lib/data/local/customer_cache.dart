import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import '../models/customer.dart';

class CachedCustomers {
  const CachedCustomers({required this.customers, required this.savedAt});

  final List<Customer> customers;
  final DateTime savedAt;
}

/// Contract for the offline cache (bonus requirement: show the last list when
/// the device has no connection).
abstract interface class CustomerCache {
  Future<void> save(List<Customer> customers);

  Future<CachedCustomers?> read();
}

/// Stores the first page as JSON in SharedPreferences. Small enough for the
/// 20-item first page and works on Android, iOS and web without extra plugins.
class SharedPrefsCustomerCache implements CustomerCache {
  static const _customersKey = 'cached_customers_v1';
  static const _savedAtKey = 'cached_customers_saved_at_v1';

  @override
  Future<void> save(List<Customer> customers) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _customersKey,
      jsonEncode(customers.map((customer) => customer.toJson()).toList()),
    );
    await prefs.setString(_savedAtKey, DateTime.now().toIso8601String());
  }

  @override
  Future<CachedCustomers?> read() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_customersKey);
    if (raw == null) return null;
    try {
      final decoded = jsonDecode(raw);
      if (decoded is! List) return null;
      final customers = decoded
          .whereType<Map<String, dynamic>>()
          .map(Customer.fromJson)
          .toList(growable: false);
      final savedAt = DateTime.tryParse(prefs.getString(_savedAtKey) ?? '') ?? DateTime.now();
      return CachedCustomers(customers: customers, savedAt: savedAt);
    } on FormatException {
      return null;
    }
  }
}
