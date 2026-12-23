/// Domain model for a customer. Parsing lives here so the rest of the app
/// never touches raw JSON.
class Customer {
  const Customer({
    required this.id,
    required this.firstName,
    required this.lastName,
    required this.email,
    required this.phone,
    required this.imageUrl,
    required this.company,
    required this.address,
  });

  final int id;
  final String firstName;
  final String lastName;
  final String email;
  final String phone;
  final String imageUrl;
  final Company company;
  final Address address;

  String get fullName => '$firstName $lastName'.trim();

  String get initials {
    final first = firstName.isEmpty ? '' : firstName[0];
    final last = lastName.isEmpty ? '' : lastName[0];
    final value = '$first$last'.toUpperCase();
    return value.isEmpty ? '?' : value;
  }

  factory Customer.fromJson(Map<String, dynamic> json) {
    return Customer(
      id: _asInt(json['id']),
      firstName: _asString(json['firstName']),
      lastName: _asString(json['lastName']),
      email: _asString(json['email']),
      phone: _asString(json['phone']),
      imageUrl: _asString(json['image']),
      company: Company.fromJson(_asMap(json['company'])),
      address: Address.fromJson(_asMap(json['address'])),
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'firstName': firstName,
        'lastName': lastName,
        'email': email,
        'phone': phone,
        'image': imageUrl,
        'company': company.toJson(),
        'address': address.toJson(),
      };
}

class Company {
  const Company({required this.name, required this.department, required this.title});

  final String name;
  final String department;
  final String title;

  factory Company.fromJson(Map<String, dynamic> json) => Company(
        name: _asString(json['name']),
        department: _asString(json['department']),
        title: _asString(json['title']),
      );

  Map<String, dynamic> toJson() => {'name': name, 'department': department, 'title': title};
}

class Address {
  const Address({
    required this.street,
    required this.city,
    required this.state,
    required this.postalCode,
    required this.country,
  });

  final String street;
  final String city;
  final String state;
  final String postalCode;
  final String country;

  /// Single-line form used on the list tile and the detail header.
  String get formatted {
    final parts = [street, city, state, postalCode, country]
        .where((part) => part.trim().isNotEmpty)
        .toList();
    return parts.join(', ');
  }

  factory Address.fromJson(Map<String, dynamic> json) => Address(
        street: _asString(json['address']),
        city: _asString(json['city']),
        state: _asString(json['state']),
        postalCode: _asString(json['postalCode']),
        country: _asString(json['country']),
      );

  Map<String, dynamic> toJson() => {
        'address': street,
        'city': city,
        'state': state,
        'postalCode': postalCode,
        'country': country,
      };
}

/// One page of the paginated users endpoint.
class PagedCustomers {
  const PagedCustomers({
    required this.customers,
    required this.total,
    required this.skip,
    required this.limit,
  });

  final List<Customer> customers;
  final int total;
  final int skip;
  final int limit;

  bool get hasMore => skip + customers.length < total;

  factory PagedCustomers.fromJson(Map<String, dynamic> json) {
    final users = json['users'];
    final customers = users is List
        ? users
            .whereType<Map<String, dynamic>>()
            .map(Customer.fromJson)
            .toList(growable: false)
        : const <Customer>[];
    return PagedCustomers(
      customers: customers,
      total: _asInt(json['total'], fallback: customers.length),
      skip: _asInt(json['skip']),
      limit: _asInt(json['limit'], fallback: customers.length),
    );
  }
}

String _asString(Object? value) => value is String ? value : '';

int _asInt(Object? value, {int fallback = 0}) {
  if (value is int) return value;
  if (value is num) return value.toInt();
  if (value is String) return int.tryParse(value) ?? fallback;
  return fallback;
}

Map<String, dynamic> _asMap(Object? value) =>
    value is Map<String, dynamic> ? value : const <String, dynamic>{};
