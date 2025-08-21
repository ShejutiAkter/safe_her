import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_background_service/flutter_background_service.dart';
import 'package:fluttertoast/fluttertoast.dart';
import 'package:geocoding/geocoding.dart';
import 'package:geolocator/geolocator.dart';
import 'package:flutter_background_messenger/flutter_background_messenger.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:women_safety/screens/chat/chat_list_screen.dart';
import 'package:women_safety/screens/profile_screen.dart';
import 'package:firebase_auth/firebase_auth.dart';

import '../components/PrimaryButton.dart';
import '../db/db_services.dart';
import '../models/contactsm.dart';
import '../services/incident_service.dart';
import 'contact/add_contacts.dart';
import 'home_screen.dart';

class BottomNavMenu extends StatefulWidget {
  const BottomNavMenu({super.key});

  @override
  State<BottomNavMenu> createState() => _BottomNavMenuState();
}

class _BottomNavMenuState extends State<BottomNavMenu> {
  int currentIndex = 0;
  final messenger = FlutterBackgroundMessenger();
  Position? _currentPosition;
  String? _currentAddress;
  String _currentCity = "";
  final _incidentService = IncidentService();
  bool isServiceRunning = true;

  final List<Widget> pages = [
    HomeScreen(),
    AddContactsPage(),
    ChatListScreen(),
    ProfileScreen(),
    SizedBox(),
  ];

  @override
  void initState() {
    super.initState();
    _requestPermissions();
    _flutterBackgroundService();
  }

  void onTapped(int index) {
    setState(() {
      currentIndex = index;
    });
  }

  Future<void> _requestPermissions() async {
    // Request necessary permissions before starting the app
    await [
      Permission.location,
      Permission.sms,
      Permission.ignoreBatteryOptimizations,
    ].request();
  }

  Future<void> _flutterBackgroundService() async{
    FlutterBackgroundService().on('shake').listen((event) async {
      final lat = event?['lat'];
      final lng = event?['lng'];

      if (lat != null && lng != null) {
        print('Location is $lat and $lng');

        final message =
            "Emergency! I'm here: https://maps.google.com/?q=$lat,$lng";

        final incidentDescription = "Emergency alert triggered by shake gesture. User location: https://maps.google.com/?q=$lat,$lng";

        try {
          sendSMSToAllContacts(message);
          await _createIncident(incidentDescription);
        } catch (e) {
          print("Error sending SMS: $e");
        }
      }
    });
  }


  Future<void> _getCurrentLocation() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Fluttertoast.showToast(msg: 'Please enable location services');
        return;
      }

      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Fluttertoast.showToast(msg: 'Location permission denied');
          return;
        }
      }

      if (permission == LocationPermission.deniedForever) {
        Fluttertoast.showToast(msg: 'Location permissions are permanently denied');
        return;
      }

      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
        timeLimit: const Duration(seconds: 10),
      );

      setState(() {
        _currentPosition = position;
      });

      await _getAddressFromLatLon(position);
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to get location: ${e.toString()}');
      print('Location error: $e');
    }
  }

  Future<void> _getAddressFromLatLon(Position position) async {
    try {
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        Placemark place = placemarks.first;

        setState(() {
          _currentAddress =
          "${place.name}, ${place.locality}, ${place.postalCode}, ${place.country}";
          _currentCity = place.locality ?? place.administrativeArea ?? "Unknown";
        });

        print("Address: $_currentAddress");
      } else {
        setState(() {
          _currentAddress = "Unknown location";
          _currentCity = "Unknown";
        });
      }
    } catch (e) {
      Fluttertoast.showToast(msg: 'Failed to get address: ${e.toString()}');
      print('Address error: $e');
    }
  }


  Future<void> _getCurrentCity() async {
    try {
      bool serviceEnabled = await Geolocator.isLocationServiceEnabled();
      if (!serviceEnabled) {
        Fluttertoast.showToast(msg: "Please enable location services");
        return;
      }

      // Check location permission
      LocationPermission permission = await Geolocator.checkPermission();
      if (permission == LocationPermission.denied) {
        permission = await Geolocator.requestPermission();
        if (permission == LocationPermission.denied) {
          Fluttertoast.showToast(msg: "Location permission denied");
          return;
        }
      }

      // Get current position with timeout
      Position position = await Geolocator.getCurrentPosition(
        desiredAccuracy: LocationAccuracy.high,
      ).timeout(
        const Duration(seconds: 15),
        onTimeout: () {
          throw TimeoutException('Location fetch timeout');
        },
      );

      // Get address from coordinates
      List<Placemark> placemarks = await placemarkFromCoordinates(
        position.latitude,
        position.longitude,
      );

      if (placemarks.isNotEmpty) {
        final placemark = placemarks.first;

        // Try city/locality
        if (placemark.locality != null && placemark.locality!.isNotEmpty) {
          setState(() {
            _currentCity = placemark.locality ?? "Unknown";
          });
        }

        // Try district/subAdministrativeArea
        if (placemark.subAdministrativeArea != null &&
            placemark.subAdministrativeArea!.isNotEmpty) {
          setState(() {
            _currentCity = placemark.subAdministrativeArea ?? "Unknown";
          });
        }

        // Try division/administrativeArea
        if (placemark.administrativeArea != null &&
            placemark.administrativeArea!.isNotEmpty) {
          setState(() {
            _currentCity = placemark.administrativeArea ?? "Unknown";
          });
        }

        setState(() {
          _currentCity = "Unknown";
        });
      } else {
        setState(() {
          _currentCity = "Unknown";
        });
      }
    } catch (e) {
      if (kDebugMode) {
        print('Error getting current city: $e');
      }
      Fluttertoast.showToast(msg: "Failed to get current location");
    }
  }


  Future<void> sendSMS(String message ) async{
    try {
      DatabaseHelper dbHelper = DatabaseHelper();
      print('Message is: $message');

      List<TContact> contacts = await dbHelper.getContactList();

      for (TContact contact in contacts) {
        final phoneNumber = contact.number;

        if (phoneNumber.isNotEmpty) {
          print('message 1: $message');
          final String message1 = message;
          final success = await messenger.sendSMS(
            phoneNumber: phoneNumber,
            message: message1,
          );

          if (success) {
            print('SMS sent successfully to $phoneNumber');
          } else {
            print('Failed to send SMS to $phoneNumber');
          }
        }
      }
    } catch (e) {
      print('Error sending SMS: $e');
    }
  }


  Future<void> sendSMSToAllContacts(String message) async {
    try {
      DatabaseHelper dbHelper = DatabaseHelper();
      print('Message is: $message');

      List<TContact> contacts = await dbHelper.getContactList();

      for (TContact contact in contacts) {
        final phoneNumber = contact.number;

        if (phoneNumber.isNotEmpty) {
          final success = await messenger.sendSMS(
            phoneNumber: phoneNumber,
            message: message,
          );

          if (success) {
            print('SMS sent successfully to $phoneNumber');
          } else {
            print('Failed to send SMS to $phoneNumber');
          }
        }
      }
    } catch (e) {
      print('Error sending SMS: $e');
    }
  }


  Future<void> _createIncident(String description) async {
    try {
      final userId = FirebaseAuth.instance.currentUser?.uid;
      if (userId == null) {
        Fluttertoast.showToast(msg: "Please login to send alerts");
        return;
      }

      if (_currentPosition == null) {
        await _getCurrentLocation();
      }

      if (_currentPosition == null) {
        Fluttertoast.showToast(msg: "Could not get location");
        return;
      }

      // Create incident in Firebase
      await _incidentService.createIncident(
        userId: userId,
        description: description,
        latitude: _currentPosition!.latitude,
        longitude: _currentPosition!.longitude,
        severity: 'emergency',
      );

      Fluttertoast.showToast(msg: "Alert sent successfully");
    } catch (e) {
      print('Error creating incident: $e');
      Fluttertoast.showToast(msg: "Error sending alert: ${e.toString()}");
    }
  }

  showModelSafeHome(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) {
        return Container(
          height: MediaQuery.of(context).size.height / 1.4,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
          ),
          padding: const EdgeInsets.all(14.0),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Text(
                "SEND YOUR CURRENT LOCATION IMMEDIATELY TO YOUR EMERGENCY CONTACTS",
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 20),
              ),
              SizedBox(height: 10),
              if (_currentPosition != null) Text(_currentAddress ?? ""),
              PrimaryButton(
                title: "GET LOCATION",
                onPressed: () async {
                   await _getCurrentLocation();
                  if (mounted) {
                    Fluttertoast.showToast(
                      msg: "Location Update Successfully.",
                    );
                  }
                },
              ),
              SizedBox(height: 10),
              PrimaryButton(
                title: "SEND ALERT",
                onPressed: () async {
                  Navigator.pop(context);
                  print('Send Alert');
                  List<TContact> contactList =
                      await DatabaseHelper().getContactList();
                  print(contactList);
                  if (contactList.isEmpty) {
                    Fluttertoast.showToast(
                      msg: "Emergency contact list is empty",
                    );
                    return;
                  }

                  await _getCurrentLocation();

                  if (_currentPosition == null) {
                    Fluttertoast.showToast(msg: "Could not fetch location.");
                    return;
                  }

                  await _getAddressFromLatLon(_currentPosition!); // Wait for full address

                  if (_currentAddress == null || _currentAddress!.isEmpty) {
                    Fluttertoast.showToast(msg: "Could not fetch address.");
                    return;
                  }
                  String fullAddress = _currentAddress ?? "";
                  String filteredAddress ='';
                  List<String> addressParts = fullAddress.split(',').map((e) => e.trim()).toList();

                  if (addressParts.length > 1) {
                    filteredAddress = addressParts.sublist(1).join(', ');
                    print(filteredAddress);
                  }

                  String googleMapLink = "https://www.google.com/maps/search/?api=1&query=${_currentPosition!.latitude},${_currentPosition!.longitude}";
                  String messageBody = "I'm in trouble! My location: $googleMapLink Address: $filteredAddress";

                  String incidentDescription = "Emergency alert triggered by SOS Button. User location: $googleMapLink";

                  await _createIncident(incidentDescription);
                  await sendSMS(messageBody);

                },
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: pages[currentIndex],

      // Floating Action Button
      floatingActionButton: FloatingActionButton(
        onPressed: () {
          showModelSafeHome(context);
        },
        backgroundColor: Colors.red,
        shape: const CircleBorder(),
        child: const Icon(Icons.sos, color: Colors.white),
      ),
      floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,

      // Bottom Navigation Bar replacement
      bottomNavigationBar: BottomAppBar(
        shape: CircularNotchedRectangle(),
        notchMargin: 6,
        child: SizedBox(
          height: 60,
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              buildNavItem(Icons.home, 'Home', 0),
              buildNavItem(Icons.contacts, 'Contacts', 1),
              const SizedBox(width: 48), // space for FAB
              buildNavItem(Icons.chat, 'Chat', 2),
              buildNavItem(Icons.person, 'Profile', 3),
            ],
          ),
        ),
      ),
    );
  }

  Widget buildNavItem(IconData icon, String label, int index) {
    final isSelected = currentIndex == index;
    return GestureDetector(
      onTap: () => onTapped(index),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(icon, color: isSelected ? Colors.red : Colors.grey),
          Text(label, style: TextStyle(color: isSelected ? Colors.red : Colors.grey, fontSize: 12)),
        ],
      ),
    );
  }

}
