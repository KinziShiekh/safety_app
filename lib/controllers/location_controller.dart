import 'package:get/get.dart';
import 'package:geolocator/geolocator.dart';
import 'package:share_plus/share_plus.dart';
import '../services/location_service.dart';

class LocationController extends GetxController {
  final LocationService _locationService = LocationService();

  final currentPosition = Rxn<Position>();
  final locationMessage = ''.obs;
  final isLoading = false.obs;

  Future<void> getCurrentLocation() async {
    try {
      isLoading.value = true;
      currentPosition.value = await _locationService.getCurrentLocation();
      locationMessage.value = _locationService.getLocationMessage(currentPosition.value!);
    } catch (e) {
      Get.snackbar('Error', 'Failed to get location: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }

  Future<void> shareLocation() async {
    try {
      isLoading.value = true;
      currentPosition.value = await _locationService.getCurrentLocation();
      final locationUrl = _locationService.getLocationMessage(currentPosition.value!);
      
      await Share.share(
        'I need help! My current location: $locationUrl',
        subject: 'Emergency - My Location',
      );
    } catch (e) {
      Get.snackbar('Error', 'Failed to share location: ${e.toString()}');
    } finally {
      isLoading.value = false;
    }
  }
}
