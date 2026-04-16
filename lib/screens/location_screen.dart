import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class LocationScreen extends StatefulWidget {
  const LocationScreen({super.key});

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  static const String _prototypeNumber = '6382460823';
  bool _isSending = false;

  Future<Position> _captureLiveLocation() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Location services are disabled. Please enable GPS.');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required to share live location.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  String _buildMapsLink(Position position) {
    return 'https://www.google.com/maps/search/?api=1&query=${position.latitude},${position.longitude}';
  }

  String _buildAlertMessage(String mapsLink) {
    return 'EMERGENCY ALERT from Kaaval Udhavi. '
        'Live location: $mapsLink';
  }

  Future<void> _shareOnWhatsApp() async {
    if (_isSending) {
      return;
    }
    setState(() => _isSending = true);
    try {
      final Position position = await _captureLiveLocation();
      final String mapsLink = _buildMapsLink(position);
      final String message = _buildAlertMessage(mapsLink);
      final Uri whatsappUri = Uri.parse(
        'https://wa.me/91$_prototypeNumber?text=${Uri.encodeComponent(message)}',
      );

      final bool launched = await launchUrl(
        whatsappUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnackBar('Unable to open WhatsApp.');
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  Future<void> _openGoogleMapsWithCurrentLocation() async {
    if (_isSending) {
      return;
    }
    setState(() => _isSending = true);
    try {
      final Position position = await _captureLiveLocation();
      final Uri mapsUri = Uri.parse(_buildMapsLink(position));

      final bool launched = await launchUrl(
        mapsUri,
        mode: LaunchMode.externalApplication,
      );
      if (!launched && mounted) {
        _showSnackBar('Unable to open Google Maps.');
      }
    } catch (error) {
      if (mounted) {
        _showSnackBar(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isSending = false);
      }
    }
  }

  void _showSnackBar(String message) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(message)),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: const Color(0xFF800000),
        centerTitle: true,
        title: const Text(
          "Kaaval Udhavi - CITIZEN SAFETY APP",
          style: TextStyle(fontSize: 14),
        ),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Column(
            children: [

              const SizedBox(height: 10),

              const Text(
                "Select one of the following services to enable your family/friends to track your live location & movement",
                style: TextStyle(fontSize: 16),
              ),

              const SizedBox(height: 20),

              // WhatsApp Button
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _isSending ? null : _shareOnWhatsApp,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    color: Colors.green,
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Center(
                    child: _isSending
                        ? const SizedBox(
                            width: 22,
                            height: 22,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: Colors.white,
                            ),
                          )
                        : const Text(
                            "WhatsApp",
                            style: TextStyle(
                              color: Colors.white,
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                  ),
                ),
              ),

              const SizedBox(height: 15),

              // Google Maps Button
              InkWell(
                borderRadius: BorderRadius.circular(10),
                onTap: _isSending ? null : _openGoogleMapsWithCurrentLocation,
                child: Container(
                  width: double.infinity,
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  decoration: BoxDecoration(
                    border: Border.all(color: Colors.green, width: 2),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: const Center(
                    child: Text(
                      "Google Maps",
                      style: TextStyle(
                        color: Colors.black,
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 20),

              instructionBox(
                title: "WhatsApp Instructions",
                content:
                "1. Please ensure Whatsapp installed in your mobile.\n"
                    "2. Click above Whatsapp Button.\n"
                    "3. Select required friends or family contact.",
              ),

              const SizedBox(height: 15),

              instructionBox(
                title: "Google Map Instructions",
                content:
                "1. Please ensure Google Map is installed in your mobile.\n"
                    "2. Click on above Google Map Button.\n"
                    "3. Click on Location Icon.",
              ),

              const SizedBox(height: 20),

              const Text(
                "Incase of any Distress/Emergency,\npress below red emergency button",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 14),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget instructionBox({required String title, required String content}) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        border: Border.all(color: Colors.green, width: 1.5),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
                fontWeight: FontWeight.bold, fontSize: 16),
          ),
          const SizedBox(height: 8),
          Text(content),
          const SizedBox(height: 5),
          const Text(
            "View more ▼",
            style: TextStyle(color: Colors.red),
          )
        ],
      ),
    );
  }
}
