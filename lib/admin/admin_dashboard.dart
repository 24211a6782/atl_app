import 'package:flutter/material.dart';

class AdminDashboard extends StatelessWidget {
  final Map<String, dynamic> profile;

  const AdminDashboard({
    super.key,
    required this.profile,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('ATL Admin'),
      ),
      body: Center(
        child: Text(
          'Welcome, ${profile['name'] ?? 'Admin'}\n\n'
          'Admin Dashboard',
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