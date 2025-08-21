import 'package:cloud_firestore/cloud_firestore.dart';

class Incident {
  final String id;
  final String userId;
  final String description;
  final double latitude;
  final double longitude;
  final DateTime timestamp;
  final String status; // 'pending', 'in_progress', 'resolved'
  final String severity; // 'emergency', 'normal',

  Incident({
    required this.id,
    required this.userId,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.timestamp,
    required this.status,
    required this.severity,
  });

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'userId': userId,
      'description': description,
      'latitude': latitude,
      'longitude': longitude,
      'timestamp': timestamp,
      'status': status,
      'severity': severity,
    };
  }

  factory Incident.fromMap(Map<String, dynamic> map) {
    return Incident(
      id: map['id'] ?? '',
      userId: map['userId'] ?? '',
      description: map['description'] ?? '',
      latitude: map['latitude'] ?? 0.0,
      longitude: map['longitude'] ?? 0.0,
      timestamp: (map['timestamp'] as Timestamp).toDate(),
      status: map['status'] ?? 'pending',
      severity: map['severity'] ?? 'high',
    );
  }
}
