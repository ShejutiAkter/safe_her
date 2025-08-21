import 'package:flutter/material.dart';
import '../../models/user_model.dart' as model;
import '../../services/auth_service.dart';
import '../bottom_nav_menu.dart';

class VerificationScreen extends StatelessWidget {
  final model.User user;
  final _authService = AuthService();

  VerificationScreen({Key? key, required this.user}) : super(key: key);

  Widget _buildStatusContent(BuildContext context) {
    if (user.isBlocked) {
      return Column(
        children: [
          Icon(Icons.block, size: 100, color: Colors.red),
          SizedBox(height: 24),
          Text(
            'Account Blocked',
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Colors.red,
            ),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          Text(
            'Your account has been blocked. Please contact support for assistance.',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.red[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.red[200]!, width: 1),
            ),
            child: Column(
              children: [
                _buildInfoRow('Name', user.name ?? 'Not provided'),
                Divider(color: Colors.red[200]),
                _buildInfoRow('Email', user.email),
                Divider(color: Colors.red[200]),
                _buildInfoRow('Phone', user.phoneNumber ?? 'Not provided'),
              ],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () async {
              // Check status again
              final updatedUser = await _authService.getUserData(user.id);
              if (updatedUser?.isBlocked == false) {
                if (updatedUser?.isVerified == true) {
                  Navigator.pushReplacement(
                    context,
                    MaterialPageRoute(builder: (context) => BottomNavMenu()),
                  );
                } else {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        'Your account is still pending verification.',
                      ),
                    ),
                  );
                }
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Your account is still blocked.'),
                    backgroundColor: Colors.red,
                  ),
                );
              }
            },
            icon: Icon(Icons.refresh),
            label: Text('Check Account Status'),
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.red,
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      );
    } else {
      return Column(
        children: [
          Icon(Icons.verified_user_outlined, size: 100, color: Colors.orange),
          SizedBox(height: 24),
          Text(
            'Account Verification Required',
            style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 16),
          Text(
            'Your account is pending verification. Please wait for admin approval to access the app.',
            style: TextStyle(fontSize: 16, color: Colors.grey[600]),
            textAlign: TextAlign.center,
          ),
          SizedBox(height: 24),
          Container(
            padding: EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: Colors.orange[50],
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.orange[200]!, width: 1),
            ),
            child: Column(
              children: [
                _buildInfoRow('Name', user.name ?? 'Not provided'),
                Divider(color: Colors.orange[200]),
                _buildInfoRow('Email', user.email),
                Divider(color: Colors.orange[200]),
                _buildInfoRow('Phone', user.phoneNumber ?? 'Not provided'),
              ],
            ),
          ),
          SizedBox(height: 24),
          ElevatedButton.icon(
            onPressed: () async {
              // Check verification status again
              final updatedUser = await _authService.getUserData(user.id);
              if (updatedUser?.isBlocked == true) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(
                    builder:
                        (context) => VerificationScreen(user: updatedUser!),
                  ),
                );
              } else if (updatedUser?.isVerified == true) {
                Navigator.pushReplacement(
                  context,
                  MaterialPageRoute(builder: (context) => BottomNavMenu()),
                );
              } else {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text(
                      'Your account is still pending verification.',
                    ),
                  ),
                );
              }
            },
            icon: Icon(Icons.refresh),
            label: Text('Check Verification Status'),
            style: ElevatedButton.styleFrom(
              padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
            ),
          ),
        ],
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: SingleChildScrollView(
          padding: EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _buildStatusContent(context),
              SizedBox(height: 16),
              TextButton.icon(
                onPressed: () async {
                  await _authService.signOut();
                  Navigator.pushReplacementNamed(context, '/login');
                },
                icon: Icon(Icons.logout),
                label: Text('Sign Out'),
                style: TextButton.styleFrom(
                  foregroundColor:
                      user.isBlocked ? Colors.red : Colors.grey[700],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildInfoRow(String label, String value) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: 8),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.bold,
              color: Colors.grey[700],
            ),
          ),
          Text(value, style: TextStyle(color: Colors.grey[900])),
        ],
      ),
    );
  }
}
