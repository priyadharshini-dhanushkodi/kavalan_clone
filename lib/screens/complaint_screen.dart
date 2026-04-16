import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class ComplaintScreen extends StatelessWidget {
  const ComplaintScreen({super.key});

  static const String _prototypePoliceNumber = '6382460823';

  Future<void> _launchDialer(BuildContext context) async {
    final Uri dialUri = Uri(scheme: 'tel', path: '100');
    final bool launched = await launchUrl(
      dialUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open dialer app.')),
      );
    }
  }

  Future<void> _launchSmsApp(BuildContext context) async {
    const message =
        'Emergency complaint from Kaaval Udhavi app. Please respond immediately.';
    final Uri smsUri = Uri(
      scheme: 'sms',
      path: _prototypePoliceNumber,
      queryParameters: <String, String>{'body': message},
    );

    final bool launched = await launchUrl(
      smsUri,
      mode: LaunchMode.externalApplication,
    );
    if (!launched && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Unable to open messages app.')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Voice / Mobile Complaint"),
        backgroundColor: const Color(0xFF7B1E3A),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [

            const SizedBox(height: 20),

            // Dial Text
            const Text(
              "DIAL 112 / 100 / 101",
              style: TextStyle(
                fontSize: 22,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7B1E3A),
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              "Press below dial button for police / fire emergency",
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 25),

            // Green Call Button
            Container(
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                boxShadow: [
                  BoxShadow(
                    color: Colors.grey.shade400,
                    blurRadius: 10,
                    spreadRadius: 3,
                  )
                ],
              ),
              child: CircleAvatar(
                radius: 50,
                backgroundColor: Colors.green,
                child: IconButton(
                  icon: const Icon(Icons.call, size: 40, color: Colors.white),
                    onPressed: () => _launchDialer(context),
                ),
              ),
            ),

            const SizedBox(height: 25),

            const Text(
              "Dial with your registered mobile number",
              style: TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 20),

            const Text(
              "MOBILE COMPLAINT",
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.bold,
                color: Color(0xFF7B1E3A),
              ),
            ),

            const SizedBox(height: 10),

            const Text(
              "Press below button for mobile based assistance",
              textAlign: TextAlign.center,
            ),

            const SizedBox(height: 25),

            // Complaint Icon Button
            InkWell(
              borderRadius: BorderRadius.circular(20),
              onTap: () => _launchSmsApp(context),
              child: Container(
                padding: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: const Color(0xFFD81B60),
                  borderRadius: BorderRadius.circular(20),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey.shade400,
                      blurRadius: 10,
                    )
                  ],
                ),
                child: const Icon(
                  Icons.edit_document,
                  size: 50,
                  color: Colors.white,
                ),
              ),
            ),

            const SizedBox(height: 30),

            // Language Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF7B1E3A),
              ),
              onPressed: () {},
              child: const Text("ENG | தமிழ்"),
            ),

          ],
        ),
      ),
    );
  }
}
