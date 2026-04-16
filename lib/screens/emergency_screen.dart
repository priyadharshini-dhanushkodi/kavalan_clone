import 'package:flutter/material.dart';
import 'complaint_screen.dart';
import 'location_screen.dart';
import 'other_services_screen.dart';
import 'route_planner_screen.dart';

class EmergencyScreen extends StatelessWidget {
  const EmergencyScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.white,
      appBar: AppBar(
        backgroundColor: const Color(0xFF800000),
        centerTitle: true,
        title: const Text(
          "Kaaval Udhavi - CITIZEN SAFETY APP",
          style: TextStyle(fontSize: 14),
        ),
      ),
      body: SingleChildScrollView(
        child: Column(
          children: [

            const SizedBox(height: 20),

            const Text(
              "KAAVAL UTHAVI",
              style: TextStyle(
                fontSize: 26,
                fontWeight: FontWeight.bold,
                color: Color(0xFF800000),
              ),
            ),

            const SizedBox(height: 5),

            const Text(
              "காவல் உதவி",
              style: TextStyle(
                fontSize: 18,
                color: Color(0xFF800000),
              ),
            ),

            const SizedBox(height: 20),

            const Text(
              "Press the Button in Emergency",
              style: TextStyle(fontSize: 16),
            ),

            const SizedBox(height: 30),

            // 🔴 Emergency Circular Button
            GestureDetector(
              onTap: () {
                // Intentionally no logging in production.
              },
              child: Container(
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [
                      Color(0xFFFF4C4C),
                      Color(0xFFB30000),
                    ],
                  ),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.grey,
                      blurRadius: 15,
                      spreadRadius: 5,
                    ),
                  ],
                ),
                child: const Center(
                  child: Text(
                    "EMERGENCY",
                    style: TextStyle(
                      fontSize: 20,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),
            ),

            const SizedBox(height: 30),

            const Text(
              "You will receive a call from Police",
              style: TextStyle(fontSize: 14),
            ),

            const SizedBox(height: 30),

            // 🟣 Navigate to Voice / Complaint Page
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                padding: const EdgeInsets.symmetric(
                    horizontal: 30, vertical: 12),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const ComplaintScreen(),
                  ),
                );
              },
              child: const Text(
                "VOICE / MOBILE COMPLAINT",
                style: TextStyle(color: Colors.white),
              ),
            ),

            const SizedBox(height: 20),

            // 🟢 Location Sharing Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                padding: const EdgeInsets.symmetric(
                    horizontal: 30, vertical: 12),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const LocationScreen(),
                  ),
                );
              },
              child: const Text(
                "LOCATION SHARING",
                style: TextStyle(color: Colors.white),
              ),
            ),

            const SizedBox(height: 20),

            // 🟤 Other Services Button
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                padding: const EdgeInsets.symmetric(
                    horizontal: 30, vertical: 12),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const OtherServicesScreen(),
                  ),
                );
              },
              child: const Text(
                "OTHER SERVICES",
                style: TextStyle(color: Colors.white),
              ),
            ),

            const SizedBox(height: 20),

            // 🔴 Safer route planner (risk-minimizing path)
            ElevatedButton(
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF800000),
                padding: const EdgeInsets.symmetric(
                  horizontal: 30,
                  vertical: 12,
                ),
              ),
              onPressed: () {
                Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (context) => const RoutePlannerScreen(),
                  ),
                );
              },
              child: const Text(
                "SAFEST ROUTE",
                style: TextStyle(color: Colors.white),
              ),
            ),

            const SizedBox(height: 30),

            // 🌐 Language Toggle (UI Only)
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [

                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: const Color(0xFF800000),
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "ENG",
                    style: TextStyle(color: Colors.white),
                  ),
                ),

                const SizedBox(width: 10),

                Container(
                  padding: const EdgeInsets.symmetric(
                      horizontal: 20, vertical: 8),
                  decoration: BoxDecoration(
                    color: Colors.grey,
                    borderRadius: BorderRadius.circular(20),
                  ),
                  child: const Text(
                    "தமிழ்",
                    style: TextStyle(color: Colors.black),
                  ),
                ),
              ],
            ),

            const SizedBox(height: 30),

            const Text(
              "POWERED BY",
              style: TextStyle(
                fontSize: 12,
                letterSpacing: 2,
              ),
            ),

            const SizedBox(height: 10),

            const Icon(
              Icons.account_balance,
              size: 50,
              color: Color(0xFF800000),
            ),

            const SizedBox(height: 40),
          ],
        ),
      ),
    );
  }
}
