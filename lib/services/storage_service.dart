import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_auth/firebase_auth.dart';
import '../models/emergency_contact.dart';

class StorageService {
  final FirebaseFirestore _firestore = FirebaseFirestore.instance;
  final FirebaseAuth _auth = FirebaseAuth.instance;

  Future<List<EmergencyContact>> getEmergencyContacts() async {
    try {
      final user = _auth.currentUser;
      if (user == null) return [];

      final snapshot = await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('emergency_contacts')
          .get();

      return snapshot.docs.map((doc) {
        final data = doc.data();
        return EmergencyContact(
          id: doc.id,
          name: data['name'] ?? '',
          phone: data['phone'] ?? '',
          relation: data['relation'] ?? '',
        );
      }).toList();
    } catch (e) {
      print('Error loading contacts: $e');
      return [];
    }
  }

  Future<void> addEmergencyContact(EmergencyContact contact) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('emergency_contacts')
          .add({
        'name': contact.name,
        'phone': contact.phone,
        'relation': contact.relation,
        'createdAt': FieldValue.serverTimestamp(),
      });
    } catch (e) {
      print('Error adding contact: $e');
      rethrow;
    }
  }

  Future<void> deleteEmergencyContact(String id) async {
    try {
      final user = _auth.currentUser;
      if (user == null) throw Exception('User not logged in');

      await _firestore
          .collection('users')
          .doc(user.uid)
          .collection('emergency_contacts')
          .doc(id)
          .delete();
    } catch (e) {
      print('Error deleting contact: $e');
      rethrow;
    }
  }
}
