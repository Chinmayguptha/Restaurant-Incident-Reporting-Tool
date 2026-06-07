class AppUser {
  const AppUser({
    required this.uid,
    required this.email,
    required this.displayName,
    required this.role,
    required this.storeIds,
    required this.createdAt,
  });

  final String uid;
  final String email;
  final String displayName;
  final String role;
  final List<String> storeIds;
  final DateTime createdAt;

  bool get isAdmin => role == 'admin';
  bool get isManager => role == 'manager' || isAdmin;
  bool get isStaff => role == 'staff';

  factory AppUser.fromJson(Map<String, dynamic> json) {
    final rawStoreIds = json['store_ids'];
    List<String> ids;
    if (rawStoreIds is List) {
      ids = rawStoreIds.map((e) => e.toString()).toList();
    } else {
      ids = [];
    }

    return AppUser(
      uid: json['id'] as String,
      email: json['email'] as String? ?? '',
      displayName: json['display_name'] as String? ?? '',
      role: json['role'] as String? ?? 'staff',
      storeIds: ids,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': uid,
      'email': email,
      'display_name': displayName,
      'role': role,
      'store_ids': storeIds,
    };
  }

  bool canAccessStore(String storeId) {
    if (isAdmin) return true;
    return storeIds.contains(storeId);
  }

  bool canUpdateStatus() => isManager;
}
