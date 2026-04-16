import 'package:flutter/material.dart';
import 'screens/emergency_screen.dart';

void main() {
  runApp(const KavalanApp());
}

class KavalanApp extends StatelessWidget {
  const KavalanApp({super.key});

  @override
  Widget build(BuildContext context) {
    return const MaterialApp(
      debugShowCheckedModeBanner: false,
      home: EmergencyScreen(),
    );
  }
}