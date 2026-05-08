import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:latlong2/latlong.dart';

class LocationProvider extends ChangeNotifier {
  LatLng? _currentLocation;
  String _currentAddress = '';
  bool _isLoading = false;
  bool _permissionGranted = false;

  LatLng? get currentLocation => _currentLocation;
  String get currentAddress => _currentAddress;
  bool get isLoading => _isLoading;
  bool get permissionGranted => _permissionGranted;
  bool get hasLocation => _currentLocation != null;

  Future<bool> requestLocation() async {
    _isLoading = true;
    notifyListeners();

    try {
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
      }

      if (permission == LocationPermission.deniedForever) {
        _isLoading = false;
        _permissionGranted = false;
        notifyListeners();
        return false;
      }

      if (permission == LocationPermission.whileInUse ||
          permission == LocationPermission.always) {
        final position = await Geolocator.getCurrentPosition(
          locationSettings: const LocationSettings(
            accuracy: LocationAccuracy.high,
          ),
        );
        _currentLocation = LatLng(position.latitude, position.longitude);
        _currentAddress = 'Your current location';
        _permissionGranted = true;
        _isLoading = false;
        notifyListeners();
        return true;
      }
    } catch (e) {
      debugPrint('Location error: $e');
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  void setManualLocation(LatLng location, String address) {
    _currentLocation = location;
    _currentAddress = address;
    _permissionGranted = true;
    notifyListeners();
  }

  double distanceTo(LatLng target) {
    if (_currentLocation == null) return 0;
    final distance = const Distance();
    return distance(_currentLocation!, target) / 1000;
  }
}
