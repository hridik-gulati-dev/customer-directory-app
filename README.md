# Customer Directory

A small Flutter app that lists customers from the free [dummyjson.com](https://dummyjson.com/docs/users) API, with paginated scrolling, debounced search, a detail screen, and proper loading / empty / error states. Built as a take-home task for Teammity.

## Features

**Required**

- **Customer list** - photo, full name, email and company name for each customer.
- **Pagination** - loads 20 customers at a time as you scroll; a footer shows a spinner while the next page is loading, a tap-to-retry when a page fails, and "End of list" when the data runs out.
- **Pull to refresh** - reloads the first page without clearing the list you are looking at.
- **Search** - calls `GET /users/search?q=...` and is debounced by 400 ms, so the API is only hit once you stop typing. Clearing the field goes back to the unfiltered list.
- **Detail screen** - fetches `GET /users/{id}` and shows phone, address, company, job title and department. The list payload is used as an instant placeholder so the screen never flashes empty.
- **States** - first-load spinner, empty search result, error screen with a **Retry** button, an inline error when a *page* fails mid-scroll, and a distinct "no internet" message.

**Bonus**

- **Dark mode** - a toggle in the app bar, driven by a `ThemeCubit`, with Material 3 light and dark schemes.
- **Offline cache** - the first page is written to `SharedPreferences`. If the first request fails and a cached list exists, the app shows the cached customers with a "Showing saved results" banner instead of an error screen.
- **Responsive layout** - below 900 px wide it is a single list with a pushed detail route; at 900 px and above it becomes a list + detail split view, which is what you get on a tablet or the web.

## Architecture

The app is split into three layers, and each one only knows about the layer below it.

```
lib/
  core/
    api/dummy_json_api.dart        # HTTP client + ApiException (no Flutter imports)
    theme/app_theme.dart           # light / dark ThemeData
  data/
    models/customer.dart           # Customer, Company, Address, PagedCustomers (+ JSON)
    local/customer_cache.dart      # CustomerCache interface + SharedPreferences impl
    repositories/
      customer_repository.dart     # the contract the UI depends on
      api_customer_repository.dart # API + cache implementation
  presentation/
    bloc/                          # CustomerListBloc, CustomerDetailCubit, ThemeCubit
    screens/                       # list pane, detail screen, responsive shell
    widgets/                       # tiles, avatars, empty / error / offline views
```

- **UI** - widgets only read state from a bloc and send events. No widget calls `http` or reads `SharedPreferences`.
- **State management** - `CustomerListBloc` owns the list: first page, pagination, debounce timer, refresh, retry and the offline fallback. `CustomerDetailCubit` owns one customer. `ThemeCubit` owns light/dark.
- **API** - `DummyJsonApi` wraps `package:http`, sets a 15 s timeout, and converts every failure into an `ApiException` that says whether it was a network failure (so the UI can say "no internet" and offer Retry) or a server/format error.

## State management: why BLoC

- The list screen has real state transitions - initial load, loading more, refreshing, search results, error, cached fallback - and `flutter_bloc` makes each one an explicit, testable event and state instead of a pile of booleans in `setState`.
- Events are a natural fit for the debounce: a keystroke cancels the previous timer and only the settled query is dispatched to the API.
- Blocs are plain Dart classes, so the list logic is unit-testable without pumping widgets, and `BlocBuilder` keeps rebuilds scoped to the part of the tree that cares.
- `Cubit`, from the same package, covers the two simpler screens (theme and one customer) where a full event stream would be noise.

I have used Flutter BLoC before, so the structure here is one I can walk through in a technical discussion.

## Getting started

```bash
flutter pub get
flutter run -d chrome        # or: flutter run -d android / -d ios
```

Tests and analysis:

```bash
flutter test
flutter analyze
```

The app talks to `https://dummyjson.com` by default. To point it somewhere else (a mock server, a staging proxy), override the base URL at build time:

```bash
flutter run --dart-define=API_BASE_URL=http://localhost:8080
```

### API calls used

| Purpose | Endpoint |
| --- | --- |
| First page / next page | `GET /users?limit=20&skip=N` |
| Search | `GET /users/search?q=<query>&limit=20&skip=N` |
| Detail | `GET /users/{id}` |

## Tests

`flutter test` runs 14 tests:

- `test/models/customer_test.dart` - JSON parsing, missing/malformed fields, `toJson` round-trip used by the cache, and `hasMore` on the last page.
- `test/repositories/api_customer_repository_test.dart` - the repository builds the right URLs (`/users` with `limit`/`skip`, `/users/search` with `q`), parses responses, caches only the first page, and turns an HTTP 500 into a non-network `ApiException` and a transport failure into a network one. Uses `MockClient`, so no real network calls.
- `test/widgets/customer_list_pane_test.dart` - the list renders name, email and company; the search field is debounced (no API call inside the window, one call after it) and shows the empty state; a failed load shows the error screen with **Retry** and recovers when tapped; a failed load with a cache shows the saved list and the offline banner.

`test/support/fake_customer_repository.dart` is a hand-written fake, so the tests need no mocking framework.

## Assumptions and known limitations

- **Search matches dummyjson's own semantics.** `/users/search?q=` matches on several name fields (and a few others) rather than a strict "full name contains", so results follow whatever the API returns. The UI treats it as "search customers by name".
- **Only the first page is cached.** The offline fallback is a "last known list" (20 customers), not a full offline mode; pagination and search need the network.
- **Offline is detected from request failures**, not from a connectivity plugin. This keeps the dependency list small and works identically on Android, iOS and web.
- **The detail screen always refetches** `/users/{id}` even though the list response already contains the full user, because the brief specifies the detail endpoint. The list data is shown while that request is in flight.
- **Images** use `Image.network` with the initials avatar as the error fallback; there is no disk image cache.
- **Dark mode is a runtime toggle, not persisted** between launches, and it does not follow the system after the first manual switch.
- **The responsive split view is width-based only** (900 px breakpoint); it does not use a device-type check, so a narrow desktop window gets the phone layout.
- No localisation, no analytics, no CI pipeline.

## What I would improve with more time

- Persist the theme choice, and cache more than one page (for example the last visited page and the current search) so offline browsing keeps working past 20 rows.
- Add an offline write queue or at least a "last synced at" label on the cached banner.
- Cover the bloc itself with `bloc_test` (pagination appending, debounce cancellation, refresh keeping the list) and add an integration test that drives the real app against a recorded API fixture.
- Add pagination-friendly keys and a small fade-in for new rows, and a skeleton loader instead of a centred spinner on first load.
- Split the app into feature modules with `go_router` deep links (`/customers/:id`) so a web URL opens the detail directly.
- Run the API through a typed client (`retrofit` or `openapi_generator`) once the schema is stable, and add golden tests for the tile and detail layouts.
