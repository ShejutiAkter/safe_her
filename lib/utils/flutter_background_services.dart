import 'dart:async';
import 'dart:ui';

import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:shake_detector/shake_detector.dart';
import 'package:geolocator/geolocator.dart';
import 'package:vibration/vibration.dart';

@pragma('vm:entry-point')
void onServiceStarted(ServiceInstance service) {
  DartPluginRegistrant.ensureInitialized();

  int shakeCount = 0;
  Timer? resetTimer;

  ShakeDetector.autoStart(onShake: () async {
    final serviceEnabled = await Geolocator.isLocationServiceEnabled();
    final permission = await Geolocator.checkPermission();

    if (!serviceEnabled || permission == LocationPermission.denied) {
      print("Location not available. Shake ignored.");
      return;
    }

    shakeCount++;
    if (shakeCount == 1) {
      resetTimer = Timer(const Duration(seconds: 3), () => shakeCount = 0);
    }

    if (shakeCount >= 2) {
      resetTimer?.cancel();
      shakeCount = 0;

      try {
        final position = await Geolocator.getCurrentPosition();

        if (await Vibration.hasVibrator()) {
          Vibration.vibrate(duration: 500);
        }

        // Instead of sending SMS here (background isolate limitation),
        // send event to main isolate to handle SMS sending
        service.invoke('shake', {
          'lat': position.latitude.toString(),
          'lng': position.longitude.toString(),
        });
      } catch (e) {
        print("Error in background shake logic: $e");
      }
    }
  });

  service.on('stopService').listen((_) {
    service.stopSelf();
  });
}

Future<void> initializeService() async {
  final service = FlutterBackgroundService();

  await service.configure(
    androidConfiguration: AndroidConfiguration(
      onStart: onServiceStarted,
      autoStart: true,
      isForegroundMode: true,
      notificationChannelId: 'shake_service',
      initialNotificationTitle: 'Shake Detection Running',
      initialNotificationContent: 'Monitoring background shake',
      foregroundServiceNotificationId: 888,
    ),
    iosConfiguration: IosConfiguration(),
  );

  await service.startService();
}
