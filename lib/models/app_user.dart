enum UserRole {
  admin,
  pharmacist,
  staff,
}

extension UserRoleX on UserRole {
  String get label {
    switch (this) {
      case UserRole.admin:
        return 'مسؤول';
      case UserRole.pharmacist:
        return 'صيدلي';
      case UserRole.staff:
        return 'موظف';
    }
  }

  String get firestoreValue => name;

  bool get canEditInventory => this == UserRole.admin || this == UserRole.pharmacist;
  bool get canDeleteInventory => this == UserRole.admin;
  bool get canAdjustStock => this == UserRole.admin || this == UserRole.pharmacist;
  bool get canViewAudit => this == UserRole.admin || this == UserRole.pharmacist;
  bool get canManageUsers => this == UserRole.admin;
}

UserRole userRoleFromString(String? value) {
  switch ((value ?? '').trim().toLowerCase()) {
    case 'admin':
    case 'مسؤول':
      return UserRole.admin;
    case 'pharmacist':
    case 'صيدلي':
      return UserRole.pharmacist;
    case 'staff':
    case 'موظف':
      return UserRole.staff;
    default:
      // Keep existing installations usable before an admin assigns roles.
      return UserRole.admin;
  }
}
