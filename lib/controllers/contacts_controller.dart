import 'package:get/get.dart';
import 'package:flutter_contacts/flutter_contacts.dart';
import 'package:permission_handler/permission_handler.dart';
import '../services/storage_service.dart';
import '../models/emergency_contact.dart';
import 'dart:math';

class ContactsController extends GetxController {
  final StorageService _storageService = StorageService();

  final contacts = <EmergencyContact>[].obs;
  final isLoading = false.obs;
  final phoneContacts = <Contact>[].obs;
  final isPhoneContactsLoading = false.obs;

  @override
  void onInit() {
    super.onInit();
    loadContacts();
    _initializeDefaultContacts();
  }

  Future<void> loadContacts() async {
    try {
      isLoading.value = true;
      contacts.value = await _storageService.getEmergencyContacts();
    } catch (e) {
      Get.snackbar('Error', 'Failed to load contacts: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> _initializeDefaultContacts() async {
    try {
      final existingContacts = await _storageService.getEmergencyContacts();
      
      // Only add default contacts if no contacts exist
      if (existingContacts.isEmpty) {
        final defaultContacts = [
          EmergencyContact(
            id: _generateId(),
            name: 'Police',
            phone: '15', // Pakistan emergency police number
            relation: 'Emergency Service',
          ),
          EmergencyContact(
            id: _generateId(),
            name: 'Ambulance',
            phone: '1122', // Pakistan emergency ambulance number
            relation: 'Emergency Service',
          ),
        ];

        for (final contact in defaultContacts) {
          await _storageService.addEmergencyContact(contact);
        }
        
        await loadContacts();
      }
    } catch (e) {
      // Silently fail - don't show error for default contacts
      print('Failed to initialize default contacts: $e');
    }
  }

  Future<void> loadPhoneContacts() async {
    try {
      isPhoneContactsLoading.value = true;

      // Request contacts permission
      final status = await Permission.contacts.request();
      if (!status.isGranted) {
        Get.snackbar('Permission Denied', 'Contacts permission is required');
        return;
      }

      // Load contacts
      if (await FlutterContacts.requestPermission()) {
        final contacts = await FlutterContacts.getContacts(
          withProperties: true,
          withPhoto: false,
        );
        phoneContacts.value = contacts;
      }
    } catch (e) {
      Get.snackbar('Error', 'Failed to load phone contacts: ${e.toString()}');
    } finally {
      isPhoneContactsLoading.value = false;
    }
  }

  Future<void> addContact(String name, String phone, String relation) async {
    try {
      final contact = EmergencyContact(
        id: _generateId(),
        name: name,
        phone: phone,
        relation: relation,
      );
      await _storageService.addEmergencyContact(contact);
      await loadContacts();
      Get.snackbar('Success', 'Contact added successfully');
      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'Failed to add contact: ${e.toString()}');
    }
  }

  Future<void> addPhoneContact(Contact contact, {String relation = 'Friend'}) async {
    try {
     
      String phone = '';
      if (contact.phones.isNotEmpty) {
        phone = contact.phones.first.number;
      }

      if (phone.isEmpty) {
        Get.snackbar('Error', 'Contact has no phone number');
        return;
      }

      final emergencyContact = EmergencyContact(
        id: _generateId(),
        name: contact.displayName,
        phone: phone,
        relation: relation,
      );
      await _storageService.addEmergencyContact(emergencyContact);
      await loadContacts();
      Get.snackbar('Success', 'Contact added successfully');
      Get.back();
    } catch (e) {
      Get.snackbar('Error', 'Failed to add contact: ${e.toString()}');
    }
  }

  Future<void> deleteContact(String id) async {
    try {
      await _storageService.deleteEmergencyContact(id);
      await loadContacts();
      Get.snackbar('Success', 'Contact deleted successfully');
    } catch (e) {
      Get.snackbar('Error', 'Failed to delete contact: ${e.toString()}');
    }
  }

  String _generateId() {
    final random = Random();
    return DateTime.now().millisecondsSinceEpoch.toString() + random.nextInt(1000).toString();
  }
}
