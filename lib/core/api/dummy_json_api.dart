import 'dart:async';
import 'dart:convert';

import 'package:http/http.dart' as http;

/// Error raised by the API layer. [isNetworkError] is true when the request
/// never reached the server, which is what drives the "no connection" state.
class ApiException implements Exception {
  const ApiException(
    this.message, {
    this.isNetworkError = false,
    this.statusCode,
  });

  final String message;
  final bool isNetworkError;
  final int? statusCode;

  @override
  String toString() => 'ApiException($message, network: $isNetworkError)';
}

/// Thin HTTP client for dummyjson.com. It knows nothing about Flutter widgets.
class DummyJsonApi {
  DummyJsonApi({http.Client? client, Uri? baseUri, Duration? timeout})
      : _client = client ?? http.Client(),
        _baseUri = baseUri ?? Uri.parse(defaultBaseUrl),
        _timeout = timeout ?? const Duration(seconds: 15);

  /// Override at build time with
  /// `flutter run --dart-define=API_BASE_URL=https://staging.example.com`.
  static const String defaultBaseUrl = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://dummyjson.com',
  );

  final http.Client _client;
  final Uri _baseUri;
  final Duration _timeout;

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? query,
  }) async {
    final uri = _baseUri.replace(
      path: '${_baseUri.path}$path',
      queryParameters: query,
    );
    try {
      final response =
          await _client.get(uri, headers: const {'Accept': 'application/json'}).timeout(_timeout);
      if (response.statusCode != 200) {
        throw ApiException(
          'The server responded with HTTP ${response.statusCode}.',
          statusCode: response.statusCode,
        );
      }
      final decoded = jsonDecode(response.body);
      if (decoded is! Map<String, dynamic>) {
        throw const ApiException('Unexpected response from the server.');
      }
      return decoded;
    } on ApiException {
      rethrow;
    } on TimeoutException {
      throw const ApiException(
        'The request timed out. Check your connection and try again.',
        isNetworkError: true,
      );
    } on http.ClientException catch (error) {
      throw ApiException(
        'Could not reach the server: ${error.message}',
        isNetworkError: true,
      );
    } on FormatException {
      throw const ApiException('The server returned malformed data.');
    }
  }
}
