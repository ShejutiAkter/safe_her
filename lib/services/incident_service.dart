import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:uuid/uuid.dart';
import '../models/incident_model.dart';

class IncidentService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final _uuid = const Uuid();

  // Create a new incident
  Future<Incident> createIncident({
    required String userId,
    required String description,
    required double latitude,
    required double longitude,
    String severity = 'high',
  }) async {
    try {
      final incidentId = _uuid.v4();
      final incident = Incident(
        id: incidentId,
        userId: userId,
        description: description,
        latitude: latitude,
        longitude: longitude,
        timestamp: DateTime.now(),
        status: 'pending',
        severity: severity,
      );

      await _firestore
          .collection('incidents')
          .doc(incidentId)
          .set(incident.toMap());

      print('Incident created successfully: $incidentId');
      return incident;
    } catch (e) {
      print('Error creating incident: $e');
      throw e;
    }
  }

  // Get all incidents for a user
  Stream<List<Incident>> getUserIncidents(String userId) {
    try {
      return _firestore
          .collection('incidents')
          .where('userId', isEqualTo: userId)
          .snapshots()
          .map((snapshot) {
            final incidents =
                snapshot.docs
                    .map((doc) => Incident.fromMap(doc.data()))
                    .toList();

            // Sort manually since we're waiting for the index
            incidents.sort((a, b) => b.timestamp.compareTo(a.timestamp));

            return incidents;
          });
    } catch (e) {
      print('Error getting user incidents: $e');
      return Stream.value([]);
    }
  }

  // Update incident status
  Future<void> updateIncidentStatus(String incidentId, String status) async {
    try {
      await _firestore.collection('incidents').doc(incidentId).update({
        'status': status,
      });
      print('Incident status updated successfully');
    } catch (e) {
      print('Error updating incident status: $e');
      throw e;
    }
  }

  // Delete an incident
  Future<void> deleteIncident(String incidentId) async {
    try {
      await _firestore.collection('incidents').doc(incidentId).delete();
      print('Incident deleted successfully');
    } catch (e) {
      print('Error deleting incident: $e');
      throw e;
    }
  }
}
