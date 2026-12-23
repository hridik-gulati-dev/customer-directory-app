import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../data/models/customer.dart';
import '../../data/repositories/customer_repository.dart';
import '../bloc/customer_detail_cubit.dart';
import '../widgets/customer_tile.dart';
import '../widgets/state_views.dart';

/// Detail screen: fetches `/users/{id}` so it always shows fresh data, while
/// the list payload is used as an instant placeholder.
class CustomerDetailScreen extends StatelessWidget {
  const CustomerDetailScreen({
    super.key,
    required this.customerId,
    this.initialCustomer,
    this.showBackButton = true,
  });

  final int customerId;
  final Customer? initialCustomer;
  final bool showBackButton;

  @override
  Widget build(BuildContext context) {
    return BlocProvider<CustomerDetailCubit>(
      create: (context) => CustomerDetailCubit(
        repository: context.read<CustomerRepository>(),
        initialCustomer: initialCustomer,
      )..load(customerId),
      child: Scaffold(
        appBar: AppBar(
          automaticallyImplyLeading: showBackButton,
          title: const Text('Customer details'),
        ),
        body: BlocBuilder<CustomerDetailCubit, CustomerDetailState>(
          builder: (context, state) {
            final customer = state.customer;
            if (customer == null && state.status == CustomerDetailStatus.failure) {
              return ErrorStateView(
                message: state.errorMessage ?? 'Could not load this customer.',
                onRetry: () => context.read<CustomerDetailCubit>().load(customerId),
              );
            }
            if (customer == null) {
              return const Center(child: CircularProgressIndicator());
            }
            return _CustomerDetailBody(customer: customer);
          },
        ),
      ),
    );
  }
}

class _CustomerDetailBody extends StatelessWidget {
  const _CustomerDetailBody({required this.customer});

  final Customer customer;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.all(20),
      children: [
        Row(
          children: [
            CustomerAvatar(customer: customer, radius: 36),
            const SizedBox(width: 16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    customer.fullName,
                    style: theme.textTheme.headlineSmall
                        ?.copyWith(fontWeight: FontWeight.w600),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    customer.email,
                    style: theme.textTheme.bodyMedium
                        ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ],
        ),
        const SizedBox(height: 24),
        _DetailCard(
          title: 'Contact',
          icon: Icons.phone_outlined,
          rows: [
            _DetailRow(icon: Icons.phone_outlined, label: 'Phone', value: customer.phone),
            _DetailRow(icon: Icons.mail_outline_rounded, label: 'Email', value: customer.email),
          ],
        ),
        const SizedBox(height: 12),
        _DetailCard(
          title: 'Work',
          icon: Icons.business_rounded,
          rows: [
            _DetailRow(icon: Icons.business_rounded, label: 'Company', value: customer.company.name),
            _DetailRow(icon: Icons.badge_outlined, label: 'Job title', value: customer.company.title),
            _DetailRow(icon: Icons.workspaces_outline, label: 'Department', value: customer.company.department),
          ],
        ),
        const SizedBox(height: 12),
        _DetailCard(
          title: 'Address',
          icon: Icons.location_on_outlined,
          rows: [
            _DetailRow(
              icon: Icons.location_on_outlined,
              label: 'Address',
              value: customer.address.formatted,
            ),
          ],
        ),
      ],
    );
  }
}

class _DetailCard extends StatelessWidget {
  const _DetailCard({required this.title, required this.icon, required this.rows});

  final String title;
  final IconData icon;
  final List<Widget> rows;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Card(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(icon, size: 18, color: theme.colorScheme.primary),
                const SizedBox(width: 8),
                Text(
                  title,
                  style: theme.textTheme.titleSmall
                      ?.copyWith(fontWeight: FontWeight.w600),
                ),
              ],
            ),
            const SizedBox(height: 10),
            ...rows,
          ],
        ),
      ),
    );
  }
}

class _DetailRow extends StatelessWidget {
  const _DetailRow({required this.icon, required this.label, required this.value});

  final IconData icon;
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 16, color: theme.colorScheme.onSurfaceVariant),
          const SizedBox(width: 10),
          SizedBox(
            width: 92,
            child: Text(
              label,
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ),
          Expanded(
            child: Text(
              value.isEmpty ? '-' : value,
              style: theme.textTheme.bodyMedium,
            ),
          ),
        ],
      ),
    );
  }
}
