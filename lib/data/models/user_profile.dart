class UserProfile {
  final String id;
  final String displayName;
  final String phoneNumber;
  final String email;
  final String avatar;
  final String vehicleModel; // e.g. "Royal Enfield Himalayan 450"
  final String vehicleType;  // "Motorcycle", "Bicycle", "Car"
  final String emergencyContact;
  final String bloodGroup;
  final double totalKmRidden;
  final int completedRidesCount;

  UserProfile({
    required this.id,
    required this.displayName,
    this.phoneNumber = '+91 98765 43210',
    this.email = 'yanshaj@ridepulse.app',
    this.avatar = '🏍️',
    this.vehicleModel = 'Himalayan 450 🏔️',
    this.vehicleType = 'Motorcycle',
    this.emergencyContact = '+91 98765 00000 (Dad)',
    this.bloodGroup = 'O+',
    this.totalKmRidden = 1428.5,
    this.completedRidesCount = 18,
  });

  UserProfile copyWith({
    String? id,
    String? displayName,
    String? phoneNumber,
    String? email,
    String? avatar,
    String? vehicleModel,
    String? vehicleType,
    String? emergencyContact,
    String? bloodGroup,
    double? totalKmRidden,
    int? completedRidesCount,
  }) {
    return UserProfile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      email: email ?? this.email,
      avatar: avatar ?? this.avatar,
      vehicleModel: vehicleModel ?? this.vehicleModel,
      vehicleType: vehicleType ?? this.vehicleType,
      emergencyContact: emergencyContact ?? this.emergencyContact,
      bloodGroup: bloodGroup ?? this.bloodGroup,
      totalKmRidden: totalKmRidden ?? this.totalKmRidden,
      completedRidesCount: completedRidesCount ?? this.completedRidesCount,
    );
  }

  Map<String, dynamic> toJson() => {
        'id': id,
        'displayName': displayName,
        'phoneNumber': phoneNumber,
        'email': email,
        'avatar': avatar,
        'vehicleModel': vehicleModel,
        'vehicleType': vehicleType,
        'emergencyContact': emergencyContact,
        'bloodGroup': bloodGroup,
        'totalKmRidden': totalKmRidden,
        'completedRidesCount': completedRidesCount,
      };

  factory UserProfile.fromJson(Map<String, dynamic> json) => UserProfile(
        id: json['id'] as String? ?? 'user_1',
        displayName: json['displayName'] as String? ?? 'Yanshaj',
        phoneNumber: json['phoneNumber'] as String? ?? '+91 98765 43210',
        email: json['email'] as String? ?? 'yanshaj@ridepulse.app',
        avatar: json['avatar'] as String? ?? '🏍️',
        vehicleModel: json['vehicleModel'] as String? ?? 'Himalayan 450 🏔️',
        vehicleType: json['vehicleType'] as String? ?? 'Motorcycle',
        emergencyContact: json['emergencyContact'] as String? ?? '+91 98765 00000',
        bloodGroup: json['bloodGroup'] as String? ?? 'O+',
        totalKmRidden: (json['totalKmRidden'] as num?)?.toDouble() ?? 1428.5,
        completedRidesCount: (json['completedRidesCount'] as num?)?.toInt() ?? 18,
      );
}
