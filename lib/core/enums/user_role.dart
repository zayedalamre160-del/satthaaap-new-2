/// User Role Enum
enum UserRole {
  customer,
  driver,
  admin;

  static UserRole fromString(String role) {
    if (role == 'admin') return UserRole.admin;
    return role == 'driver' ? UserRole.driver : UserRole.customer;
  }

  String toDbString() => name;
}
