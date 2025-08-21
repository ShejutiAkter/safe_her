import 'package:cloud_firestore/cloud_firestore.dart';

class User {
  final String id;
  final String email;
  final String? name;
  final String? phoneNumber;
  final String? address;
  final String? profileImage;
  final bool isVerified;
  final bool isProfileComplete;
  final bool isBlocked;
  final DateTime createdAt;

  final DateTime? verifiedAt;
  final String? idType;
  final String? idImageUrl;

  User({
    required this.id,
    required this.email,
    this.name,
    this.phoneNumber,
    this.address,
    this.profileImage,
    this.isVerified = false,
    this.isProfileComplete = false,
    this.isBlocked = false,
    required this.createdAt,
    this.verifiedAt,
    this.idType,
    this.idImageUrl,
  });

  // Convert User object to a Map
  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'email': email,
      'name': name,
      'phoneNumber': phoneNumber,
      'address': address,
      'profileImage': profileImage,
      'isVerified': isVerified,
      'isProfileComplete': isProfileComplete,
      'isBlocked': isBlocked,
      'createdAt': Timestamp.fromDate(createdAt),
      'verifiedAt': verifiedAt != null ? Timestamp.fromDate(verifiedAt!) : null,
      'idType': idType,
      'idImageUrl': idImageUrl,
    };
  }

  // Create User object from a Map
  factory User.fromMap(Map<String, dynamic> map) {
    return User(
      id: map['id'] ?? '',
      email: map['email'] ?? '',
      name: map['name'],
      phoneNumber: map['phoneNumber'],
      address: map['address'],
      profileImage: map['profileImage'],
      isVerified: map['isVerified'] ?? false,
      isProfileComplete: map['isProfileComplete'] ?? false,
      isBlocked: map['isBlocked'] ?? false,
      createdAt:
          map['createdAt'] is Timestamp
              ? (map['createdAt'] as Timestamp).toDate()
              : (map['createdAt'] is String
                  ? DateTime.parse(map['createdAt'])
                  : DateTime.now()),
      verifiedAt:
          map['verifiedAt'] is Timestamp
              ? (map['verifiedAt'] as Timestamp).toDate()
              : (map['verifiedAt'] is String
                  ? DateTime.parse(map['verifiedAt'])
                  : null),
      idType: map['idType'],
      idImageUrl: map['idImageUrl'],
    );
  }

  // Create a copy of User with modified fields
  User copyWith({
    String? id,
    String? email,
    String? name,
    String? phoneNumber,
    String? address,
    String? profileImage,
    bool? isVerified,
    bool? isProfileComplete,
    bool? isBlocked,
    DateTime? createdAt,
    DateTime? verifiedAt,
    String? idType,
    String? idImageUrl,
  }) {
    return User(
      id: id ?? this.id,
      email: email ?? this.email,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      address: address ?? this.address,
      profileImage: profileImage ?? this.profileImage,
      isVerified: isVerified ?? this.isVerified,
      isProfileComplete: isProfileComplete ?? this.isProfileComplete,
      isBlocked: isBlocked ?? this.isBlocked,
      createdAt: createdAt ?? this.createdAt,
      verifiedAt: verifiedAt ?? this.verifiedAt,
      idType: idType ?? this.idType,
      idImageUrl: idImageUrl ?? this.idImageUrl,
    );
  }
}
