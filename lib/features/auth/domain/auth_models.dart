enum UserRole { client, restaurant, livreur }

extension UserRoleX on UserRole {
  String get value => name;

  String get label {
    switch (this) {
      case UserRole.client:
        return 'Client';
      case UserRole.restaurant:
        return 'Restaurant';
      case UserRole.livreur:
        return 'Livreur';
    }
  }

  static UserRole fromValue(String value) {
    return UserRole.values.firstWhere(
      (role) => role.name == value,
      orElse: () => UserRole.client,
    );
  }
}

class SessionUser {
  final int id;
  final String name;
  final String email;
  final String? phone;
  final String role;
  final int? restaurantId;
  final String? restaurantName;

  const SessionUser({
    required this.id,
    required this.name,
    required this.email,
    this.phone,
    required this.role,
    this.restaurantId,
    this.restaurantName,
  });

  UserRole get userRole => UserRoleX.fromValue(role);

  factory SessionUser.fromMap(Map<String, dynamic> map) => SessionUser(
    id: map['id'] as int,
    name: map['name'] as String,
    email: map['email'] as String,
    phone: map['phone'] as String?,
    role: map['role'] as String,
    restaurantId: map['restaurant_id'] as int?,
    restaurantName: map['restaurant_name'] as String?,
  );
}

/// Contexte local du restaurant connecté. Les repositories l'utilisent
/// pour appliquer le cloisonnement des données sans serveur.
class TenantContext {
  static SessionUser? currentUser;
  static int? get restaurantId => currentUser?.restaurantId;

  static int requireRestaurantId() {
    final user = currentUser;
    if (user?.userRole != UserRole.restaurant || user?.restaurantId == null) {
      throw StateError('Cette action est réservée à un compte restaurant.');
    }
    return user!.restaurantId!;
  }

  static void setUser(SessionUser? user) => currentUser = user;
  static void clear() => currentUser = null;
}
