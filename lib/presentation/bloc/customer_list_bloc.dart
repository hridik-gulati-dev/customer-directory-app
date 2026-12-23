import 'dart:async';

import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/dummy_json_api.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';
import 'customer_list_event.dart';
import 'customer_list_state.dart';

/// Owns list state: first page, pagination, search debounce, refresh and the
/// offline fallback. It never imports Flutter widgets.
class CustomerListBloc extends Bloc<CustomerListEvent, CustomerListState> {
  CustomerListBloc({required CustomerRepository repository})
      : _repository = repository,
        super(const CustomerListState()) {
    on<CustomerListStarted>(_onStarted);
    on<CustomerListRetry>(_onRetry);
    on<CustomerListRefreshed>(_onRefreshed);
    on<CustomerListLoadMore>(_onLoadMore);
    on<CustomerSearchChanged>(_onSearchChanged);
    on<CustomerSearchRequested>(_onSearchRequested);
  }

  static const int pageSize = 20;
  static const Duration debounceDuration = Duration(milliseconds: 400);

  final CustomerRepository _repository;
  Timer? _debounce;

  @override
  Future<void> close() {
    _debounce?.cancel();
    return super.close();
  }

  Future<void> _onStarted(CustomerListStarted event, Emitter<CustomerListState> emit) =>
      _loadFirstPage(emit, query: state.query);

  Future<void> _onRetry(CustomerListRetry event, Emitter<CustomerListState> emit) =>
      _loadFirstPage(emit, query: state.query);

  Future<void> _onRefreshed(CustomerListRefreshed event, Emitter<CustomerListState> emit) =>
      _loadFirstPage(emit, query: state.query, keepList: true);

  void _onSearchChanged(CustomerSearchChanged event, Emitter<CustomerListState> emit) {
    final query = event.query.trim();
    if (query == state.query) return;
    // Keep the typed text in state immediately, but only hit the API once the
    // user pauses typing.
    emit(state.copyWith(query: query, clearError: true));
    _debounce?.cancel();
    _debounce = Timer(debounceDuration, () {
      if (!isClosed) add(CustomerSearchRequested(query));
    });
  }

  Future<void> _onSearchRequested(
    CustomerSearchRequested event,
    Emitter<CustomerListState> emit,
  ) =>
      _loadFirstPage(emit, query: event.query);

  Future<void> _onLoadMore(CustomerListLoadMore event, Emitter<CustomerListState> emit) async {
    if (state.status != CustomerListStatus.success ||
        state.isLoadingMore ||
        state.showingCachedData ||
        !state.hasMore) {
      return;
    }
    emit(state.copyWith(isLoadingMore: true, loadMoreFailed: false, clearError: true));
    try {
      final page = await _fetch(skip: state.customers.length, query: state.query);
      if (emit.isDone) return;
      emit(state.copyWith(
        customers: [...state.customers, ...page.customers],
        total: page.total,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      if (emit.isDone) return;
      emit(state.copyWith(
        isLoadingMore: false,
        loadMoreFailed: true,
        errorMessage: _messageFor(error),
      ));
    }
  }

  Future<void> _loadFirstPage(
    Emitter<CustomerListState> emit, {
    required String query,
    bool keepList = false,
  }) async {
    final isSearch = query.isNotEmpty;
    emit(state.copyWith(
      status: CustomerListStatus.loading,
      customers: keepList ? state.customers : const [],
      total: keepList ? state.total : 0,
      query: query,
      clearError: true,
      showingCachedData: false,
      isLoadingMore: false,
      loadMoreFailed: false,
    ));
    try {
      final page = await _fetch(skip: 0, query: query);
      if (emit.isDone) return;
      emit(state.copyWith(
        status: CustomerListStatus.success,
        customers: page.customers,
        total: page.total,
        isLoadingMore: false,
      ));
    } on ApiException catch (error) {
      if (emit.isDone) return;
      if (!isSearch) {
        // Bonus requirement: fall back to the last saved list when offline.
        final cached = await _repository.readCachedCustomers();
        if (emit.isDone) return;
        if (cached != null && cached.customers.isNotEmpty) {
          emit(state.copyWith(
            status: CustomerListStatus.success,
            customers: cached.customers,
            total: cached.customers.length,
            showingCachedData: true,
            errorMessage: _messageFor(error),
          ));
          return;
        }
      }
      emit(state.copyWith(
        status: CustomerListStatus.failure,
        errorMessage: _messageFor(error),
      ));
    }
  }

  Future<PagedCustomers> _fetch({required int skip, required String query}) {
    if (query.isEmpty) {
      return _repository.getCustomers(skip: skip, limit: pageSize);
    }
    return _repository.searchCustomers(query: query, skip: skip, limit: pageSize);
  }

  String _messageFor(ApiException error) {
    if (error.isNetworkError) {
      return 'No internet connection. Check your network and try again.';
    }
    return error.message;
  }
}
