class Store {
  const Store({
    required this.id,
    required this.name,
    required this.address,
    required this.city,
    required this.isActive,
    required this.createdAt,
  });

  final String id;
  final String name;
  final String address;
  final String city;
  final bool isActive;
  final DateTime createdAt;

  String get fullLocation => '$name — $city';

  factory Store.fromJson(Map<String, dynamic> json) {
    return Store(
      id: json['id'] as String,
      name: json['name'] as String? ?? '',
      address: json['address'] as String? ?? '',
      city: json['city'] as String? ?? '',
      isActive: json['is_active'] as bool? ?? true,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'name': name,
      'address': address,
      'city': city,
      'is_active': isActive,
    };
  }
}
