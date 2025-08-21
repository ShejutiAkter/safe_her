import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';

import '../utils/flutter_background_services.dart';

class SettingsScreen extends StatefulWidget {

  const SettingsScreen({
    super.key,
  });

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool isServiceRunning = true;
  Future<void> toggleService(bool value) async {
    final service = FlutterBackgroundService();
    if (value) {
      await initializeService();
    } else {
      service.invoke('stopService');
    }
    setState(() {
      isServiceRunning = value;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text("Settings"),
      ),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text(
              "Background Service",
              style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            const Text(
              "Toggle to enable or disable background shake detection.",
              style: TextStyle(fontSize: 16, color: Colors.black54),
            ),
            const SizedBox(height: 32),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              decoration: BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.circular(12),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black12,
                    blurRadius: 8,
                    offset: Offset(0, 2),
                  )
                ],
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  const Text(
                    "Shake Detection",
                    style: TextStyle(fontSize: 18),
                  ),
                  Switch(
                    activeColor: Colors.teal,
                    value: isServiceRunning,
                    onChanged: toggleService,
                  ),

                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
