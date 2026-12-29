class UserProfile {
  final String id;
  final String displayName;
  final String phoneNumber;
  final String email;
  final String avatar;
  final String vehicleModel;
  final String vehicleType; // "Motorcycle", "Car", "Bicycle", "Scooter"
  final String emergencyContact;
  final String bloodGroup;
  final double totalKmRidden;
  final int completedRidesCount;

  UserProfile({
    required this.id,
    required this.displayName,
    this.phoneNumber = '',
    this.email = '',
    this.avatar = '🏍️',
    this.vehicleModel = '',
    this.vehicleType = 'Motorcycle',
    this.emergencyContact = '',
    this.bloodGroup = '',
    this.totalKmRidden = 0.0,
    this.completedRidesCount = 0,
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
        displayName: json['displayName'] as String? ?? 'Rider',
        phoneNumber: json['phoneNumber'] as String? ?? '',
        email: json['email'] as String? ?? '',
        avatar: json['avatar'] as String? ?? '🏍️',
        vehicleModel: json['vehicleModel'] as String? ?? '',
        vehicleType: json['vehicleType'] as String? ?? 'Motorcycle',
        emergencyContact: json['emergencyContact'] as String? ?? '',
        bloodGroup: json['bloodGroup'] as String? ?? '',
        totalKmRidden: (json['totalKmRidden'] as num?)?.toDouble() ?? 0.0,
        completedRidesCount: (json['completedRidesCount'] as num?)?.toInt() ?? 0,
      );
}
