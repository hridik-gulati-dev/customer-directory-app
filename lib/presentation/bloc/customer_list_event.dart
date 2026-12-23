import 'package:flutter/foundation.dart';

@immutable
sealed class CustomerListEvent {
  const CustomerListEvent();
}

/// Fired once when the screen mounts.
class CustomerListStarted extends CustomerListEvent {
  const CustomerListStarted();
}

/// Pull-to-refresh.
class CustomerListRefreshed extends CustomerListEvent {
  const CustomerListRefreshed();
}

/// Infinite scroll: fetch the next page.
class CustomerListLoadMore extends CustomerListEvent {
  const CustomerListLoadMore();
}

/// Retry after an error state.
class CustomerListRetry extends CustomerListEvent {
  const CustomerListRetry();
}

/// Raw keystroke from the search field (debounced inside the bloc).
class CustomerSearchChanged extends CustomerListEvent {
  const CustomerSearchChanged(this.query);

  final String query;
}

/// Emitted by the bloc itself once the debounce window has elapsed.
class CustomerSearchRequested extends CustomerListEvent {
  const CustomerSearchRequested(this.query);

  final String query;
}
