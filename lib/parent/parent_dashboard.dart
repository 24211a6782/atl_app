import 'package:flutter/material.dart';

class ParentDashboard extends StatelessWidget {
  final Map<String, dynamic> profile;

  const ParentDashboard({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ATL Parent'),
      ),
      body: Center(
        child: Text(
          'Welcome, ${profile['name'] ?? 'Parent'}\n\n'
          'Parent Dashboard',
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