import 'package:flutter/material.dart';
import 'package:geolocator/geolocator.dart';
import 'package:url_launcher/url_launcher.dart';

class OtherServicesScreen extends StatefulWidget {
  const OtherServicesScreen({super.key});

  @override
  State<OtherServicesScreen> createState() => _OtherServicesScreenState();
}

class _OtherServicesScreenState extends State<OtherServicesScreen> {
  bool _isOpeningPoliceLocator = false;

  Future<Position> _captureLocation() async {
    final bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
    if (!serviceEnabled) {
      throw Exception('Please enable location services (GPS).');
    }

    LocationPermission permission = await Geolocator.checkPermission();
    if (permission == LocationPermission.denied) {
      permission = await Geolocator.requestPermission();
    }

    if (permission == LocationPermission.denied ||
        permission == LocationPermission.deniedForever) {
      throw Exception('Location permission is required for station locator.');
    }

    return Geolocator.getCurrentPosition(
      locationSettings: const LocationSettings(
        accuracy: LocationAccuracy.high,
      ),
    );
  }

  Future<void> _openNearestPoliceStations() async {
    if (_isOpeningPoliceLocator) {
      return;
    }

    setState(() => _isOpeningPoliceLocator = true);
    try {
      final Position position = await _captureLocation();
      final double lat = position.latitude;
      final double lng = position.longitude;

      final Uri googleMapsUri = Uri.parse(
        'https://www.google.com/maps/search/police+station/@$lat,$lng,15z',
      );
      final Uri fallbackGeoUri = Uri.parse('geo:$lat,$lng?q=police+station');

      bool launched = await launchUrl(
        googleMapsUri,
        mode: LaunchMode.externalApplication,
      );

      if (!launched) {
        launched = await launchUrl(
          fallbackGeoUri,
          mode: LaunchMode.externalApplication,
        );
      }

      if (!launched && mounted) {
        _showMessage('Unable to open a map application.');
      }
    } catch (error) {
      if (mounted) {
        _showMessage(error.toString().replaceFirst('Exception: ', ''));
      }
    } finally {
      if (mounted) {
        setState(() => _isOpeningPoliceLocator = false);
      }
    }
  }

  void _showMessage(String message) {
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
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: GridView.count(
          crossAxisCount: 2,
          mainAxisSpacing: 20,
          crossAxisSpacing: 20,
          children: [

            serviceButton(
              "POLICE\nSTATION\nLOCATOR",
              onTap: _openNearestPoliceStations,
              isLoading: _isOpeningPoliceLocator,
            ),
            serviceButton("TN POLICE\nCITIZEN SERVICES APP\nDOWNLOAD"),
            serviceButton("CONTROL\nROOM\nDIRECTORY"),
            serviceButton("CYBER\nFINANCIAL\nRELATED\nCOMPLAINT"),
            serviceButton("OTHER\nEMERGENCY\nHELPLINES"),
            serviceButton("POLICE\nVERIFICATION\nSERVICES"),
            serviceButton("E-PAYMENT\nFOR TRAFFIC\nCHALLANS"),
            serviceButton("LOST\nDOCUMENT\nREPORT"),

          ],
        ),
      ),
    );
  }

  Widget serviceButton(
    String text, {
    VoidCallback? onTap,
    bool isLoading = false,
  }) {
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: onTap,
      child: Container(
        decoration: BoxDecoration(
          color: Colors.grey.shade200,
          borderRadius: BorderRadius.circular(20),
          boxShadow: const [
            BoxShadow(
              color: Colors.black26,
              blurRadius: 8,
              offset: Offset(3, 3),
            )
          ],
        ),
        child: Center(
          child: isLoading
              ? const SizedBox(
                  width: 24,
                  height: 24,
                  child: CircularProgressIndicator(
                    strokeWidth: 2.5,
                    color: Color(0xFF800000),
                  ),
                )
              : Text(
                  text,
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF800000),
                  ),
                ),
          ),
      ),
    );
  }
}
