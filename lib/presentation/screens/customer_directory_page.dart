import 'package:flutter/material.dart';

import '../../data/models/customer.dart';
import 'customer_detail_screen.dart';
import 'customer_list_pane.dart';

/// Responsive shell (bonus requirement): a single list on phones, a master
/// detail split view on tablets and the web.
class CustomerDirectoryPage extends StatefulWidget {
  const CustomerDirectoryPage({super.key});

  static const double wideBreakpoint = 900;

  @override
  State<CustomerDirectoryPage> createState() => _CustomerDirectoryPageState();
}

class _CustomerDirectoryPageState extends State<CustomerDirectoryPage> {
  Customer? _selected;

  void _openDetail(Customer customer, bool isWide) {
    if (isWide) {
      setState(() => _selected = customer);
      return;
    }
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => CustomerDetailScreen(
          customerId: customer.id,
          initialCustomer: customer,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final isWide = constraints.maxWidth >= CustomerDirectoryPage.wideBreakpoint;
        if (!isWide) {
          return CustomerListPane(
            onCustomerSelected: (customer) => _openDetail(customer, false),
          );
        }
        return Row(
          children: [
            SizedBox(
              width: 420,
              child: CustomerListPane(
                selectedCustomerId: _selected?.id,
                onCustomerSelected: (customer) => _openDetail(customer, true),
              ),
            ),
            const VerticalDivider(width: 1),
            Expanded(
              child: _selected == null
                  ? const _SelectCustomerPlaceholder()
                  : CustomerDetailScreen(
                      key: ValueKey(_selected!.id),
                      customerId: _selected!.id,
                      initialCustomer: _selected,
                      showBackButton: false,
                    ),
            ),
          ],
        );
      },
    );
  }
}

class _SelectCustomerPlaceholder extends StatelessWidget {
  const _SelectCustomerPlaceholder();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return ColoredBox(
      color: theme.colorScheme.surfaceContainerLowest,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(Icons.people_outline_rounded,
                size: 64, color: theme.colorScheme.onSurfaceVariant),
            const SizedBox(height: 16),
            Text('Select a customer', style: theme.textTheme.titleMedium),
            const SizedBox(height: 6),
            Text(
              'Their contact and company details appear here.',
              style: theme.textTheme.bodySmall
                  ?.copyWith(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
