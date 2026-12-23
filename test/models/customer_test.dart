import 'package:customer_directory/data/models/customer.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('Customer.fromJson', () {
    test('maps the dummyjson user payload onto the domain model', () {
      final customer = Customer.fromJson(const {
        'id': 7,
        'firstName': 'Grace',
        'lastName': 'Hopper',
        'email': 'grace@example.com',
        'phone': '+1 555 0107',
        'image': 'https://example.com/grace.png',
        'company': {
          'name': 'Navy Systems',
          'department': 'Engineering',
          'title': 'Rear Admiral',
        },
        'address': {
          'address': '1 Compiler Way',
          'city': 'Arlington',
          'state': 'Virginia',
          'postalCode': '22201',
          'country': 'United States',
        },
      });

      expect(customer.id, 7);
      expect(customer.fullName, 'Grace Hopper');
      expect(customer.initials, 'GH');
      expect(customer.company.title, 'Rear Admiral');
      expect(customer.address.formatted,
          '1 Compiler Way, Arlington, Virginia, 22201, United States');
    });

    test('survives missing or malformed fields', () {
      final customer = Customer.fromJson(const {'id': '3'});

      expect(customer.id, 3);
      expect(customer.fullName, '');
      expect(customer.initials, '?');
      expect(customer.company.name, '');
      expect(customer.address.formatted, '');
    });

    test('round-trips through toJson for the offline cache', () {
      final original = Customer.fromJson(const {
        'id': 1,
        'firstName': 'Alan',
        'lastName': 'Turing',
        'email': 'alan@example.com',
        'phone': '123',
        'image': '',
        'company': {'name': 'Bletchley', 'department': 'Research', 'title': 'Cryptanalyst'},
        'address': {'address': 'Hut 8', 'city': 'Milton Keynes', 'state': '', 'postalCode': 'MK1', 'country': 'UK'},
      });

      final copy = Customer.fromJson(original.toJson());

      expect(copy.fullName, 'Alan Turing');
      expect(copy.company.name, 'Bletchley');
      expect(copy.address.postalCode, 'MK1');
    });
  });

  group('PagedCustomers', () {
    test('reports hasMore while pages remain', () {
      final page = PagedCustomers.fromJson(const {
        'users': [
          {'id': 1, 'firstName': 'A'},
          {'id': 2, 'firstName': 'B'},
        ],
        'total': 5,
        'skip': 0,
        'limit': 2,
      });

      expect(page.customers, hasLength(2));
      expect(page.hasMore, isTrue);
    });

    test('reports no more pages on the last page', () {
      final page = PagedCustomers.fromJson(const {
        'users': [
          {'id': 1},
        ],
        'total': 1,
        'skip': 0,
        'limit': 20,
      });

      expect(page.hasMore, isFalse);
    });
  });
}
