import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:http/http.dart' as http;

import 'core/api/dummy_json_api.dart';
import 'core/theme/app_theme.dart';
import 'data/local/customer_cache.dart';
import 'data/repositories/api_customer_repository.dart';
import 'data/repositories/customer_repository.dart';
import 'presentation/bloc/customer_list_bloc.dart';
import 'presentation/bloc/customer_list_event.dart';
import 'presentation/bloc/theme_cubit.dart';
import 'presentation/screens/customer_directory_page.dart';

/// Root widget. Dependencies are created once here and injected downwards so
/// the UI never talks to the network or storage directly.
class CustomerDirectoryApp extends StatefulWidget {
  const CustomerDirectoryApp({super.key, this.repository});

  /// Injectable for tests; production builds fall back to the real repository.
  final CustomerRepository? repository;

  @override
  State<CustomerDirectoryApp> createState() => _CustomerDirectoryAppState();
}

class _CustomerDirectoryAppState extends State<CustomerDirectoryApp> {
  late final CustomerRepository _repository;

  @override
  void initState() {
    super.initState();
    _repository = widget.repository ??
        ApiCustomerRepository(
          api: DummyJsonApi(client: http.Client()),
          cache: SharedPrefsCustomerCache(),
        );
  }

  @override
  Widget build(BuildContext context) {
    return RepositoryProvider<CustomerRepository>.value(
      value: _repository,
      child: BlocProvider<ThemeCubit>(
        create: (_) => ThemeCubit(),
        child: BlocBuilder<ThemeCubit, ThemeMode>(
          builder: (context, mode) {
            return MaterialApp(
              title: 'Customer Directory',
              debugShowCheckedModeBanner: false,
              theme: AppTheme.light,
              darkTheme: AppTheme.dark,
              themeMode: mode,
              home: BlocProvider<CustomerListBloc>(
                create: (_) => CustomerListBloc(repository: _repository)
                  ..add(const CustomerListStarted()),
                child: const CustomerDirectoryPage(),
              ),
            );
          },
        ),
      ),
    );
  }
}
