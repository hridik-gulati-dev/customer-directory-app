import 'package:flutter/foundation.dart';

import '../../data/models/customer.dart';

enum CustomerListStatus { initial, loading, success, failure }

@immutable
class CustomerListState {
  const CustomerListState({
    this.status = CustomerListStatus.initial,
    this.customers = const <Customer>[],
    this.query = '',
    this.total = 0,
    this.errorMessage,
    this.showingCachedData = false,
    this.isLoadingMore = false,
    this.loadMoreFailed = false,
  });

  final CustomerListStatus status;
  final List<Customer> customers;
  final String query;
  final int total;
  final String? errorMessage;

  /// True when the list came from the offline cache because the request failed.
  final bool showingCachedData;
  final bool isLoadingMore;
  final bool loadMoreFailed;

  bool get hasMore => customers.length < total;
  bool get isEmpty => customers.isEmpty;

  CustomerListState copyWith({
    CustomerListStatus? status,
    List<Customer>? customers,
    String? query,
    int? total,
    String? errorMessage,
    bool clearError = false,
    bool? showingCachedData,
    bool? isLoadingMore,
    bool? loadMoreFailed,
  }) {
    return CustomerListState(
      status: status ?? this.status,
      customers: customers ?? this.customers,
      query: query ?? this.query,
      total: total ?? this.total,
      errorMessage: clearError ? null : (errorMessage ?? this.errorMessage),
      showingCachedData: showingCachedData ?? this.showingCachedData,
      isLoadingMore: isLoadingMore ?? this.isLoadingMore,
      loadMoreFailed: loadMoreFailed ?? this.loadMoreFailed,
    );
  }
}
