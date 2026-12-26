import 'package:cloud_firestore/cloud_firestore.dart';

class UserProfileModel {
  final String uid;
  final String fullName;
  final String email;
  final String phone;
  final DateTime? createdAt;

  const UserProfileModel({
    required this.uid,
    required this.fullName,
    required this.email,
    this.phone = '',
    this.createdAt,
  });

  Map<String, dynamic> toFirestore() {
    return {
      'uid': uid,
      'fullName': fullName.trim(),
      'email': email.trim(),
      'phone': phone.trim(),
      'createdAt': FieldValue.serverTimestamp(),
    };
  }

  factory UserProfileModel.fromMap(Map<String, dynamic> map) {
    final ts = map['createdAt'];
    return UserProfileModel(
      uid: (map['uid'] ?? '') as String,
      fullName: (map['fullName'] ?? '') as String,
      email: (map['email'] ?? '') as String,
      phone: (map['phone'] ?? '') as String,
      createdAt: ts is Timestamp ? ts.toDate() : null,
    );
  }
}