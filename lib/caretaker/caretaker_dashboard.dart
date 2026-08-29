import 'package:flutter/material.dart';

class CaretakerDashboard extends StatelessWidget {
  final Map<String, dynamic> profile;

  const CaretakerDashboard({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ATL Caretaker'),
      ),
      body: Center(
        child: Text(
          'Welcome, ${profile['name'] ?? 'Caretaker'}\n\n'
          'Caretaker Dashboard',
          textAlign: TextAlign.center,
          style: const TextStyle(
            fontSize: 24,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }
}