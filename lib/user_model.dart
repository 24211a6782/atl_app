enum UserRole {
  admin,
  caretaker,
  parent,
}

UserRole userRoleFromString(String? role) {
  switch (role?.toLowerCase()) {
    case 'admin':
      return UserRole.admin;

    case 'caretaker':
      return UserRole.caretaker;

    case 'parent':
      return UserRole.parent;

    default:
      throw Exception(
        'Unknown user role: $role',
      );
  }
}