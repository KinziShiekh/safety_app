import 'package:get/get.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_sound/flutter_sound.dart';
import 'package:path_provider/path_provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'dart:io';
import '../models/emergency_contact.dart';
import '../services/location_service.dart';
import '../services/communication_service.dart';
import '../services/storage_service.dart';

class SOSController extends GetxController {
  final LocationService _locationService = LocationService();
  final CommunicationService _communicationService = CommunicationService();
  final StorageService _storageService = StorageService();
  final FlutterSoundRecorder _audioRecorder = FlutterSoundRecorder();

  final isSending = false.obs;
  final message = ''.obs;
  final selectedContacts = <EmergencyContact>[].obs;
  final isRecording = false.obs;
  String? _recordingPath;

  Future<void> sendSOS() async {
    try {
      isSending.value = true;
      message.value = 'Getting your location...';

      final position = await _locationService.getCurrentLocation();
      final locationMessage = _locationService.getLocationMessage(position);

      message.value = 'Location found. Loading contacts...';

      final contacts = await _storageService.getEmergencyContacts();

      if (contacts.isEmpty) {
        message.value =
            'No emergency contacts found. Please add contacts first.';
        isSending.value = false;
        return;
      }

      // Start audio recording
      await _startRecording();

      // If multiple contacts, show selection dialog
      if (contacts.length > 1) {
        _showContactSelectionDialog(contacts, locationMessage);
      } else {
        // If only one contact, send directly
        await _sendToContacts([contacts.first], locationMessage);
      }
    } catch (e) {
      message.value = 'Error: ${e.toString()}';
      isSending.value = false;
    }
  }

  Future<void> _startRecording() async {
    try {
      // Request microphone permission
      final status = await Permission.microphone.request();
      if (!status.isGranted) {
        message.value = 'Microphone permission denied. Cannot record audio.';
        return;
      }

      // Request storage permission for Android
      if (await Permission.storage.isDenied) {
        await Permission.storage.request();
      }

      // Request manage external storage permission for Android 11+
      if (await Permission.manageExternalStorage.isDenied) {
        await Permission.manageExternalStorage.request();
      }

      // Use public Downloads directory
      final downloadsPath = '/storage/emulated/0/Download';

      // Create Audio folder in Downloads
      final audioDir = Directory('$downloadsPath/Audio');
      if (!await audioDir.exists()) {
        await audioDir.create(recursive: true);
      }

      _recordingPath =
          '${audioDir.path}/sos_recording_${DateTime.now().millisecondsSinceEpoch}.aac';

      await _audioRecorder.startRecorder(
        toFile: _recordingPath,
        codec: Codec.aacADTS,
      );

      isRecording.value = true;

      // Stop recording after 60 seconds
      Future.delayed(const Duration(seconds: 60), () async {
        if (isRecording.value) {
          await _stopRecording();
        }
      });
    } catch (e) {
      message.value = 'Failed to start recording: ${e.toString()}';
    }
  }

  Future<void> _stopRecording() async {
    try {
      await _audioRecorder.stopRecorder();
      isRecording.value = false;

      if (_recordingPath != null) {
        message.value = 'Recording saved to: $_recordingPath';
      }
    } catch (e) {
      message.value = 'Failed to stop recording: ${e.toString()}';
    }
  }

  Future<void> stopRecording() async {
    await _stopRecording();
  }

  @override
  void onClose() {
    _audioRecorder.closeRecorder();
    super.onClose();
  }

  @override
  void onInit() {
    super.onInit();
    _audioRecorder.openRecorder();
  }

  void _showContactSelectionDialog(
    List<EmergencyContact> contacts,
    String locationMessage,
  ) {
    selectedContacts.clear();

    Get.dialog(
      AlertDialog(
        title: const Text('Select Contacts for SOS'),
        content: SizedBox(
          width: double.maxFinite,
          height: 300,
          child: ListView.builder(
            itemCount: contacts.length,
            itemBuilder: (context, index) {
              final contact = contacts[index];
              return Obx(
                () => CheckboxListTile(
                  title: Text(contact.name),
                  subtitle: Text('${contact.relation} • ${contact.phone}'),
                  value: selectedContacts.contains(contact),
                  onChanged: (bool? value) {
                    if (value == true) {
                      selectedContacts.add(contact);
                    } else {
                      selectedContacts.remove(contact);
                    }
                  },
                ),
              );
            },
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Get.back();
              isSending.value = false;
            },
            child: const Text('Cancel'),
          ),
          Obx(
            () => ElevatedButton(
              onPressed: selectedContacts.isEmpty
                  ? null
                  : () {
                      Get.back();
                      _sendToContacts(
                        selectedContacts.toList(),
                        locationMessage,
                      );
                    },
              child: const Text('Send SOS'),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _sendToContacts(
    List<EmergencyContact> contacts,
    String locationMessage,
  ) async {
    try {
      message.value = 'Sending alerts...';

      for (final contact in contacts) {
        final smsMessage = 'SOS! I need help. My location: $locationMessage';
        await _communicationService.sendSMS(contact.phone, smsMessage);

        // Also send via WhatsApp
        await _sendWhatsAppMessage(contact.phone, smsMessage);
      }

      message.value = 'SOS sent to ${contacts.length} contacts!';
    } catch (e) {
      message.value = 'Error: ${e.toString()}';
    } finally {
      isSending.value = false;
    }
  }

  Future<void> _sendWhatsAppMessage(String phone, String message) async {
    try {
      // Remove any non-digit characters from phone number
      final cleanPhone = phone.replaceAll(RegExp(r'[^\d]'), '');

      // Create WhatsApp URL
      final whatsappUrl =
          'https://wa.me/$cleanPhone?text=${Uri.encodeComponent(message)}';

      // Check if WhatsApp is installed
      final uri = Uri.parse(whatsappUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      } else {
        // WhatsApp not installed, silently continue
      }
    } catch (e) {
      // Silently fail for WhatsApp errors
    }
  }
}
