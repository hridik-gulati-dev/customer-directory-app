import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../core/api/dummy_json_api.dart';
import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';

enum CustomerDetailStatus { loading, success, failure }

@immutable
class CustomerDetailState {
  const CustomerDetailState({
    this.status = CustomerDetailStatus.loading,
    this.customer,
    this.errorMessage,
  });

  final CustomerDetailStatus status;
  final Customer? customer;
  final String? errorMessage;
}

/// Loads a single customer from `/users/{id}`.
class CustomerDetailCubit extends Cubit<CustomerDetailState> {
  CustomerDetailCubit({required CustomerRepository repository, Customer? initialCustomer})
      : _repository = repository,
        super(CustomerDetailState(
          status: initialCustomer == null
              ? CustomerDetailStatus.loading
              : CustomerDetailStatus.success,
          customer: initialCustomer,
        ));

  final CustomerRepository _repository;

  Future<void> load(int id) async {
    if (state.customer == null) {
      emit(const CustomerDetailState(status: CustomerDetailStatus.loading));
    }
    try {
      final customer = await _repository.getCustomer(id);
      if (isClosed) return;
      emit(CustomerDetailState(status: CustomerDetailStatus.success, customer: customer));
    } on ApiException catch (error) {
      if (isClosed) return;
      emit(CustomerDetailState(
        status: CustomerDetailStatus.failure,
        customer: state.customer,
        errorMessage: error.isNetworkError
            ? 'No internet connection. Check your network and try again.'
            : error.message,
      ));
    }
  }
}
