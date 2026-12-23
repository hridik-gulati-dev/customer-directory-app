import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/customer.dart';
import '../bloc/customer_list_bloc.dart';
import '../bloc/customer_list_event.dart';
import '../bloc/customer_list_state.dart';
import '../bloc/theme_cubit.dart';
import '../widgets/customer_tile.dart';
import '../widgets/state_views.dart';

/// The list screen: search bar, paginated list, pull-to-refresh and the
/// loading / empty / error states.
class CustomerListPane extends StatefulWidget {
  const CustomerListPane({
    super.key,
    required this.onCustomerSelected,
    this.selectedCustomerId,
  });

  final ValueChanged<Customer> onCustomerSelected;
  final int? selectedCustomerId;

  @override
  State<CustomerListPane> createState() => _CustomerListPaneState();
}

class _CustomerListPaneState extends State<CustomerListPane> {
  final TextEditingController _searchController = TextEditingController();
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(_onScroll);
  }

  @override
  void dispose() {
    _scrollController.removeListener(_onScroll);
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (!_scrollController.hasClients) return;
    if (_scrollController.position.extentAfter > 400) return;
    context.read<CustomerListBloc>().add(const CustomerListLoadMore());
  }

  Future<void> _refresh() {
    final bloc = context.read<CustomerListBloc>();
    bloc.add(const CustomerListRefreshed());
    return bloc.stream
        .firstWhere((state) => state.status != CustomerListStatus.loading)
        .then((_) {});
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    return Scaffold(
      appBar: AppBar(
        title: const Text('Customer Directory'),
        actions: [
          IconButton(
            tooltip: isDark ? 'Switch to light mode' : 'Switch to dark mode',
            icon: Icon(isDark ? Icons.light_mode_outlined : Icons.dark_mode_outlined),
            onPressed: () => context.read<ThemeCubit>().toggle(context),
          ),
        ],
      ),
      body: Column(
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
            child: TextField(
              controller: _searchController,
              textInputAction: TextInputAction.search,
              onChanged: (value) =>
                  context.read<CustomerListBloc>().add(CustomerSearchChanged(value)),
              decoration: InputDecoration(
                hintText: 'Search customers by name',
                prefixIcon: const Icon(Icons.search_rounded),
                suffixIcon: ValueListenableBuilder<TextEditingValue>(
                  valueListenable: _searchController,
                  builder: (context, value, _) {
                    if (value.text.isEmpty) return const SizedBox.shrink();
                    return IconButton(
                      tooltip: 'Clear search',
                      icon: const Icon(Icons.close_rounded),
                      onPressed: () {
                        _searchController.clear();
                        context
                            .read<CustomerListBloc>()
                            .add(const CustomerSearchChanged(''));
                      },
                    );
                  },
                ),
              ),
            ),
          ),
          Expanded(
            child: BlocBuilder<CustomerListBloc, CustomerListState>(
              builder: (context, state) {
                if (state.status == CustomerListStatus.loading &&
                    state.customers.isEmpty) {
                  return const Center(child: CircularProgressIndicator());
                }
                if (state.status == CustomerListStatus.failure) {
                  return ErrorStateView(
                    message: state.errorMessage ?? 'Could not load customers.',
                    onRetry: () =>
                        context.read<CustomerListBloc>().add(const CustomerListRetry()),
                  );
                }
                if (state.customers.isEmpty) {
                  return EmptyStateView(query: state.query);
                }
                return Column(
                  children: [
                    if (state.showingCachedData)
                      OfflineBanner(message: state.errorMessage ?? ''),
                    Expanded(
                      child: RefreshIndicator(
                        onRefresh: _refresh,
                        child: ListView.separated(
                          controller: _scrollController,
                          physics: const AlwaysScrollableScrollPhysics(),
                          itemCount: state.customers.length + 1,
                          separatorBuilder: (_, __) =>
                              const Divider(height: 1, indent: 78),
                          itemBuilder: (context, index) {
                            if (index == state.customers.length) {
                              return _buildFooter(context, state);
                            }
                            final customer = state.customers[index];
                            return CustomerTile(
                              customer: customer,
                              selected: customer.id == widget.selectedCustomerId,
                              onTap: () => widget.onCustomerSelected(customer),
                            );
                          },
                        ),
                      ),
                    ),
                  ],
                );
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildFooter(BuildContext context, CustomerListState state) {
    final theme = Theme.of(context);
    if (state.isLoadingMore) {
      return const Padding(
        padding: EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: SizedBox.square(
            dimension: 24,
            child: CircularProgressIndicator(strokeWidth: 2.5),
          ),
        ),
      );
    }
    if (state.loadMoreFailed) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 12),
        child: Center(
          child: TextButton.icon(
            onPressed: () =>
                context.read<CustomerListBloc>().add(const CustomerListLoadMore()),
            icon: const Icon(Icons.refresh_rounded, size: 18),
            label: const Text('Could not load more. Tap to retry'),
          ),
        ),
      );
    }
    if (!state.hasMore) {
      return Padding(
        padding: const EdgeInsets.symmetric(vertical: 20),
        child: Center(
          child: Text(
            'End of list - ${state.total} customers',
            style: theme.textTheme.bodySmall
                ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
        ),
      );
    }
    return const SizedBox(height: 32);
  }
}
