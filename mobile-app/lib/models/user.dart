class User {
  final int id;
  final String username;
  final String email;
  final String role;
  final double totalSpent;
  final bool isVip;
  final String? name;
  final String? phone;
  final String? address;
  final String? avatar;
  final DateTime? createdAt;
  final DateTime? updatedAt;
  final String? token;

  // THÊM: Registration support fields
  final String? phoneNumber; // Alias cho phone để tương thích backend
  final bool isLocked;
  final DateTime? lockedUntil;
  final bool twoFactorEnabled;

  User({
    required this.id,
    required this.username,
    required this.email,
    required this.role,
    required this.totalSpent,
    required this.isVip,
    this.name,
    this.phone,
    this.address,
    this.avatar,
    this.createdAt,
    this.updatedAt,
    this.token,
    // THÊM: Registration fields với default values
    this.phoneNumber,
    this.isLocked = false,
    this.lockedUntil,
    this.twoFactorEnabled = false,
  });

  factory User.fromJson(Map<String, dynamic> json) {
    return User(
      // Existing fields (giữ nguyên)
      id: json['id'] ?? json['userId'] ?? 0,
      username: json['username'] ?? '',
      email: json['email'] ?? '',
      role: json['role'] ?? 'user',
      totalSpent: _parseDouble(json['total_spent'] ?? json['totalSpent']),
      isVip: _parseBool(json['is_vip'] ?? json['isVip']),
      name: json['name'],
      phone: json['phone'],
      address: json['address'],
      avatar: json['avatar'],
      createdAt: json['created_at'] != null
          ? DateTime.tryParse(json['created_at'])
          : (json['createdAt'] != null
              ? DateTime.tryParse(json['createdAt'])
              : null),
      updatedAt: json['updated_at'] != null
          ? DateTime.tryParse(json['updated_at'])
          : null,
      token: json['token'],

      // THÊM: Registration fields support
      phoneNumber: json['phone_number'] ?? json['phoneNumber'],
      isLocked: _parseBool(json['is_locked']),
      lockedUntil: json['locked_until'] != null
          ? DateTime.tryParse(json['locked_until'])
          : null,
      twoFactorEnabled:
          _parseBool(json['twoFactorEnabled'] ?? json['two_factor_enabled']),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      // Existing fields (giữ nguyên)
      'id': id,
      'username': username,
      'email': email,
      'role': role,
      'total_spent': totalSpent,
      'is_vip': isVip,
      'name': name,
      'phone': phone,
      'address': address,
      'avatar': avatar,
      'created_at': createdAt?.toIso8601String(),
      'updated_at': updatedAt?.toIso8601String(),
      'token': token,

      // THÊM: Registration fields
      'phone_number': phoneNumber,
      'is_locked': isLocked,
      'locked_until': lockedUntil?.toIso8601String(),
      'twoFactorEnabled': twoFactorEnabled,
    };
  }

  // Helper method to safely parse double values (giữ nguyên)
  static double _parseDouble(dynamic value) {
    if (value == null) return 0.0;
    if (value is double) return value;
    if (value is int) return value.toDouble();
    if (value is String) {
      try {
        return double.parse(value);
      } catch (e) {
        return 0.0;
      }
    }
    return 0.0;
  }

  // Helper method to safely parse boolean values (giữ nguyên)
  static bool _parseBool(dynamic value) {
    if (value == null) return false;
    if (value is bool) return value;
    if (value is int) return value != 0;
    if (value is String) return value.toLowerCase() == 'true' || value == '1';
    return false;
  }

  // Utility getters (existing + new)
  String get displayName => name ?? username;
  bool get isAdmin => role.toLowerCase() == 'admin';
  bool get isCustomer =>
      role.toLowerCase() == 'customer' || role.toLowerCase() == 'user';

  // THÊM: Registration utility getters
  String get formattedTotalSpent =>
      '${totalSpent.toStringAsFixed(0).replaceAllMapped(
            RegExp(r'(\d{1,3})(?=(\d{3})+(?!\d))'),
            (match) => '${match[1]},',
          )} VNĐ';

  String get effectivePhoneNumber => phoneNumber ?? phone ?? '';

  bool get canAccessAdmin => isAdmin && !isLocked;

  // Create a copy with updated fields (cập nhật để bao gồm new fields)
  User copyWith({
    int? id,
    String? username,
    String? email,
    String? role,
    double? totalSpent,
    bool? isVip,
    String? name,
    String? phone,
    String? address,
    String? avatar,
    DateTime? createdAt,
    DateTime? updatedAt,
    String? token,
    // THÊM: New fields
    String? phoneNumber,
    bool? isLocked,
    DateTime? lockedUntil,
    bool? twoFactorEnabled,
  }) {
    return User(
      id: id ?? this.id,
      username: username ?? this.username,
      email: email ?? this.email,
      role: role ?? this.role,
      totalSpent: totalSpent ?? this.totalSpent,
      isVip: isVip ?? this.isVip,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      address: address ?? this.address,
      avatar: avatar ?? this.avatar,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      token: token ?? this.token,
      // THÊM: New fields
      phoneNumber: phoneNumber ?? this.phoneNumber,
      isLocked: isLocked ?? this.isLocked,
      lockedUntil: lockedUntil ?? this.lockedUntil,
      twoFactorEnabled: twoFactorEnabled ?? this.twoFactorEnabled,
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is User && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;

  @override
  String toString() {
    return 'User{id: $id, username: $username, email: $email, role: $role}';
  }
}

// Extension for user role checking (giữ nguyên + thêm mới)
extension UserRoleExtensions on User {
  bool hasRole(String roleToCheck) {
    return role.toLowerCase() == roleToCheck.toLowerCase();
  }

  bool hasAnyRole(List<String> rolesToCheck) {
    return rolesToCheck.any((roleToCheck) => hasRole(roleToCheck));
  }

  bool get canAccessAdmin => isAdmin && !isLocked;

  String get roleDisplayName {
    switch (role.toLowerCase()) {
      case 'admin':
        return 'Quản trị viên';
      case 'customer':
      case 'user':
        return 'Khách hàng';
      default:
        return role;
    }
  }

  // THÊM: Registration support methods
  bool get isAccountLocked {
    if (!isLocked) return false;

    if (lockedUntil == null) return true; // Locked indefinitely

    return DateTime.now().isBefore(lockedUntil!);
  }

  String get lockStatusMessage {
    if (!isAccountLocked) return '';

    if (lockedUntil == null) {
      return 'Tài khoản bị khóa vĩnh viễn';
    }

    final now = DateTime.now();
    final difference = lockedUntil!.difference(now);

    if (difference.inDays > 0) {
      return 'Tài khoản bị khóa trong ${difference.inDays} ngày';
    } else if (difference.inHours > 0) {
      return 'Tài khoản bị khóa trong ${difference.inHours} giờ';
    } else {
      return 'Tài khoản bị khóa trong ${difference.inMinutes} phút';
    }
  }

  String get vipStatusDisplay => isVip ? 'VIP' : 'Thông thường';
}
