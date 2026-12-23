import 'package:customer_directory/core/api/dummy_json_api.dart';
import 'package:customer_directory/core/theme/app_theme.dart';
import 'package:customer_directory/data/repositories/customer_repository.dart';
import 'package:customer_directory/presentation/bloc/customer_list_bloc.dart';
import 'package:customer_directory/presentation/bloc/customer_list_event.dart';
import 'package:customer_directory/presentation/bloc/theme_cubit.dart';
import 'package:customer_directory/presentation/screens/customer_list_pane.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';

import '../support/fake_customer_repository.dart';

Widget _wrap(CustomerRepository repository) {
  return RepositoryProvider<CustomerRepository>.value(
    value: repository,
    child: BlocProvider<ThemeCubit>(
      create: (_) => ThemeCubit(),
      child: MaterialApp(
        theme: AppTheme.light,
        home: BlocProvider<CustomerListBloc>(
          create: (_) => CustomerListBloc(repository: repository)
            ..add(const CustomerListStarted()),
          child: CustomerListPane(onCustomerSelected: (_) {}),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('renders the customer list with name, email and company',
      (tester) async {
    final repository = FakeCustomerRepository(
      customers: [
        buildCustomer(),
        buildCustomer(
          id: 2,
          firstName: 'Alan',
          lastName: 'Turing',
          email: 'alan@example.com',
          company: 'Bletchley Park',
        ),
      ],
    );

    await tester.pumpWidget(_wrap(repository));
    await tester.pumpAndSettle();

    expect(find.text('Ada Lovelace'), findsOneWidget);
    expect(find.text('alan@example.com'), findsOneWidget);
    expect(find.text('Bletchley Park'), findsOneWidget);
    expect(find.text('Analytical Engines'), findsOneWidget);
  });

  testWidgets('debounces the search field before calling the search API',
      (tester) async {
    final repository = FakeCustomerRepository(customers: [buildCustomer()]);

    await tester.pumpWidget(_wrap(repository));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'zzz');
    await tester.pump(const Duration(milliseconds: 200));
    expect(repository.searchCalls, 0, reason: 'still inside the debounce window');

    await tester.pump(const Duration(milliseconds: 300));
    await tester.pumpAndSettle();

    expect(repository.searchCalls, 1);
    expect(repository.lastQuery, 'zzz');
    expect(find.text('No customers found'), findsOneWidget);
  });

  testWidgets('shows the error state with Retry and recovers', (tester) async {
    final repository = FakeCustomerRepository(
      customers: [buildCustomer()],
      failWith: const ApiException(
        'Could not reach the server',
        isNetworkError: true,
      ),
    );

    await tester.pumpWidget(_wrap(repository));
    await tester.pumpAndSettle();

    expect(find.text('Something went wrong'), findsOneWidget);
    expect(find.text('No internet connection. Check your network and try again.'),
        findsOneWidget);
    expect(find.text('Retry'), findsOneWidget);

    repository.failWith = null;
    await tester.tap(find.text('Retry'));
    await tester.pumpAndSettle();

    expect(find.text('Ada Lovelace'), findsOneWidget);
  });

  testWidgets('falls back to the cached list when the request fails',
      (tester) async {
    final cached = [buildCustomer(firstName: 'Cached', lastName: 'Customer')];
    final repository = FakeCustomerRepository(
      failWith: const ApiException('offline', isNetworkError: true),
      cached: cached,
    );

    await tester.pumpWidget(_wrap(repository));
    await tester.pumpAndSettle();

    expect(find.text('Cached Customer'), findsOneWidget);
    expect(find.textContaining('Showing saved results'), findsOneWidget);
  });
}
