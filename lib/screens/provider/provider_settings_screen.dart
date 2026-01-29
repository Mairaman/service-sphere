import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/screens/auth/login_screen.dart';
import 'package:service_sphere/utils/colors.dart';
import 'package:url_launcher/url_launcher.dart';

class ProviderSettingsScreen extends StatelessWidget {
  const ProviderSettingsScreen({Key? key}) : super(key: key);

  void _launchURL(String url) async {
    if (await canLaunch(url)) {
      await launch(url);
    }
  }

  @override
  Widget build(BuildContext context) {
    final userProvider = Provider.of<UserProvider>(context);
    final user = userProvider.currentUser;

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text('Settings'),
        backgroundColor: AppColors.primary,
        foregroundColor: AppColors.onPrimary,
      ),
      body: ListView(
        padding: EdgeInsets.all(16),
        children: [
          // Account Section
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.email, color: AppColors.primary),
                    title: Text('Email'),
                    subtitle: Text(user?.email ?? ''),
                    onTap: () {
                      // Edit email
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.phone, color: AppColors.primary),
                    title: Text('Phone'),
                    subtitle: Text(user?.phone ?? ''),
                    onTap: () {
                      // Edit phone
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.location_on, color: AppColors.primary),
                    title: Text('Location'),
                    subtitle: Text(user?.address ?? 'Not set'),
                    onTap: () {
                      // Edit location
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          // Preferences Section
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Preferences',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 12),
                  SwitchListTile(
                    title: Text('Push Notifications'),
                    subtitle: Text('Receive job alerts and messages'),
                    value: true,
                    onChanged: (value) {
                      // Toggle notifications
                    },
                  ),
                  SwitchListTile(
                    title: Text('Location Services'),
                    subtitle: Text('Share your location with customers'),
                    value: user?.locationEnabled ?? true,
                    onChanged: (value) {
                      // Toggle location
                    },
                  ),
                  SwitchListTile(
                    title: Text('Auto Accept Jobs'),
                    subtitle: Text('Automatically accept jobs within your radius'),
                    value: false,
                    onChanged: (value) {
                      // Toggle auto accept
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          // Support Section
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Help & Support',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.help, color: AppColors.primary),
                    title: Text('Help Center'),
                    onTap: () {
                      // Open help center
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.feedback, color: AppColors.primary),
                    title: Text('Send Feedback'),
                    onTap: () {
                      // Open feedback form
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.privacy_tip, color: AppColors.primary),
                    title: Text('Privacy Policy'),
                    onTap: () {
                      _launchURL('https://yoursite.com/privacy');
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.description, color: AppColors.primary),
                    title: Text('Terms of Service'),
                    onTap: () {
                      _launchURL('https://yoursite.com/terms');
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          // About Section
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'About',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.info, color: AppColors.primary),
                    title: Text('About Service Sphere'),
                    onTap: () {
                      // Show about dialog
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.star, color: AppColors.primary),
                    title: Text('Rate the App'),
                    onTap: () {
                      // Rate app
                    },
                  ),
                  ListTile(
                    leading: Icon(Icons.share, color: AppColors.primary),
                    title: Text('Share with Friends'),
                    onTap: () {
                      // Share app
                    },
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 16),

          // Logout Section
          Card(
            elevation: 2,
            child: Padding(
              padding: EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Account Actions',
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 12),
                  ListTile(
                    leading: Icon(Icons.delete, color: Colors.red),
                    title: Text(
                      'Delete Account',
                      style: TextStyle(color: Colors.red),
                    ),
                    onTap: () {
                      _showDeleteAccountDialog(context);
                    },
                  ),
                  SizedBox(height: 8),
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: () {
                        userProvider.logout();
                        Navigator.pushAndRemoveUntil(
                          context,
                          MaterialPageRoute(builder: (context) => LoginScreen()),
                          (route) => false,
                        );
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: Colors.red,
                        foregroundColor: Colors.white,
                      ),
                      child: Text('Logout'),
                    ),
                  ),
                ],
              ),
            ),
          ),
          SizedBox(height: 30),
        ],
      ),
    );
  }

  void _showDeleteAccountDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Delete Account'),
        content: Text('Are you sure you want to delete your account? This action cannot be undone.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text('Cancel'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              // Delete account logic
            },
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: Text('Delete'),
          ),
        ],
      ),
    );
  }
}
