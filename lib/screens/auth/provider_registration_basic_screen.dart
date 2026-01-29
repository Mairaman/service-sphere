import 'package:flutter/material.dart';
import 'package:firebase_auth/firebase_auth.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/screens/auth/location_screen.dart';
import 'package:service_sphere/screens/auth/provider_description_screen.dart';
import 'package:service_sphere/providers/user_provider.dart';
import '../../utils/colors.dart';

class ProviderRegistrationBasicScreen extends StatefulWidget {
  const ProviderRegistrationBasicScreen({super.key});

  @override
  _ProviderRegistrationBasicScreenState createState() => _ProviderRegistrationBasicScreenState();
}

class _ProviderRegistrationBasicScreenState extends State<ProviderRegistrationBasicScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nameController = TextEditingController();
  final _emailController = TextEditingController();
  final _phoneController = TextEditingController();
  final _cnicController = TextEditingController();
  final _passwordController = TextEditingController();
  final _confirmPasswordController = TextEditingController();

  bool _isLoading = false;
  bool _obscurePassword = true;
  bool _obscureConfirmPassword = true;

  Map<String, dynamic>? _locationData;

  @override
  void dispose() {
    _nameController.dispose();
    _emailController.dispose();
    _phoneController.dispose();
    _cnicController.dispose();
    _passwordController.dispose();
    _confirmPasswordController.dispose();
    super.dispose();
  }

  Future<void> _navigateToLocation() async {
    if (_formKey.currentState!.validate()) {
      // Proceed to location screen
      final result = await Navigator.of(context).push(
        MaterialPageRoute(
          builder: (context) => const LocationScreen(isProvider: true),
        ),
      );

      if (result != null) {
        setState(() {
          _locationData = result;
        });

        // Now proceed with provider registration
        await _registerProviderBasic();
      }
    }
  }

  Future<void> _registerProviderBasic() async {
    if (_locationData == null) return;

    setState(() {
      _isLoading = true;
    });

    try {
      // Check Firebase initialization
      if (Firebase.apps.isEmpty) {
        if (!mounted) return;
        setState(() { _isLoading = false; });
        final proceed = await showDialog<bool>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('Firebase not initialized'),
            content: const Text('Firebase is not configured for web.\n\n'
                'You can run `flutterfire configure` to generate web options, or continue without authentication for local testing.'),
            actions: [
              TextButton(onPressed: () => Navigator.of(context).pop(false), child: const Text('Configure')),
              TextButton(onPressed: () => Navigator.of(context).pop(true), child: const Text('Continue (dev)')),
            ],
          ),
        );

        if (proceed == true) {
          if (!mounted) return;
          // Navigate to provider dashboard (after service screen)
          Navigator.pushNamedAndRemoveUntil(context, '/provider-dashboard', (route) => false);
        }
        return;
      }

      print('Step 1: Creating Firebase Auth user for provider...');
      // Create user with Firebase Auth
      final userCredential = await FirebaseAuth.instance.createUserWithEmailAndPassword(
        email: _emailController.text.trim(),
        password: _passwordController.text.trim(),
      );

      final uid = userCredential.user?.uid;
      if (uid == null) throw Exception('Failed to get user ID');

      print('Step 2: Auth user created with UID: $uid');

      // Prepare provider data for Firestore - using consistent field names
      final providerData = <String, dynamic>{
        'id': uid,
        'uid': uid,
        'fullName': _nameController.text.trim(),  // ← IMPORTANT: Use fullName, not name
        'email': _emailController.text.trim(),
        'phone': _phoneController.text.trim(),
        'cnic': _cnicController.text.trim(),
        'userType': 'provider',  // ← IMPORTANT: Use userType, not role
        'profession': '',  // To be filled in service description screen
        'latitude': _locationData!['latitude'],
        'longitude': _locationData!['longitude'],
        'address': _locationData!['address'],
        'rating': 0.0,
        'totalJobs': 0,
        'isVerified': false,
        'locationEnabled': true,
        'createdAt': FieldValue.serverTimestamp(),
        'updatedAt': FieldValue.serverTimestamp(),
        // Provider-specific fields
        'skills': [],
        'hourlyRate': 0,
        'isAvailable': true,
        'totalEarnings': 0.0,
        'portfolio': [],
        'portfolioImages': [],
        'serviceAreas': [],
        'serviceDescription': '',
        'workingHours': {
          'monday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'tuesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'wednesday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'thursday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'friday': {'start': '09:00', 'end': '17:00', 'enabled': true},
          'saturday': {'start': '10:00', 'end': '14:00', 'enabled': false},
          'sunday': {'start': '10:00', 'end': '14:00', 'enabled': false},
        },
      };

      print('Step 3: Writing provider data to Firestore...');
      // Write to central users collection
      await FirebaseFirestore.instance.collection('users').doc(uid).set(providerData);

      // Write to providers collection
      await FirebaseFirestore.instance.collection('providers').doc(uid).set(providerData);

      print('Step 4: Provider basic registration completed. Updating UserProvider...');
      
      // Update UserProvider with registration data
      if (mounted) {
        final userProvider = Provider.of<UserProvider>(context, listen: false);
        await userProvider.refreshUserData();
        print('✅ UserProvider updated with registration data');
      }

      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: const Text('Basic info saved! Now add your first service.'),
          backgroundColor: AppColors.primary,
        ),
      );

      // Navigate to service/description screen
      if (!mounted) return;
      Navigator.pushAndRemoveUntil(
        context,
        MaterialPageRoute(
          builder: (context) => ProviderDescriptionScreen(userId: uid),
        ),
        (route) => false,
      );

    } on FirebaseAuthException catch (e, st) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      print('FirebaseAuthException: ${e.code} - ${e.message}\n$st');

      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Registration error'),
          content: SingleChildScrollView(
            child: Text('${e.code}: ${e.message}\n\n$st'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    } catch (e, st) {
      if (!mounted) return;
      setState(() {
        _isLoading = false;
      });

      print('Exception during registration: $e\n$st');

      await showDialog(
        context: context,
        builder: (context) => AlertDialog(
          title: const Text('Registration error'),
          content: SingleChildScrollView(
            child: Text('$e\n\n$st'),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(context).pop(),
              child: const Text('OK'),
            ),
          ],
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('Register as Provider'),
        elevation: 0,
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SizedBox(height: 20),
                Text(
                  'Basic Information',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Step 1 of 3: Enter your basic information',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onBackground.withOpacity(0.6),
                  ),
                ),
                SizedBox(height: 24),

                // Name Field
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: 'Full Name *',
                    hintText: 'Enter your full name',
                    prefixIcon: Icon(Icons.person),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your full name';
                    }
                    if (value.length < 3) {
                      return 'Name must be at least 3 characters';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Email Field
                TextFormField(
                  controller: _emailController,
                  keyboardType: TextInputType.emailAddress,
                  decoration: InputDecoration(
                    labelText: 'Email Address *',
                    hintText: 'Enter your email',
                    prefixIcon: Icon(Icons.email),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your email';
                    }
                    if (!RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$').hasMatch(value)) {
                      return 'Please enter a valid email address';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Phone Field
                TextFormField(
                  controller: _phoneController,
                  keyboardType: TextInputType.phone,
                  decoration: InputDecoration(
                    labelText: 'Phone Number *',
                    hintText: 'Enter your phone number',
                    prefixIcon: Icon(Icons.phone),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your phone number';
                    }
                    if (value.length < 10) {
                      return 'Please enter a valid phone number';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // CNIC Field
                TextFormField(
                  controller: _cnicController,
                  keyboardType: TextInputType.number,
                  decoration: InputDecoration(
                    labelText: 'CNIC *',
                    hintText: 'Enter your CNIC number',
                    prefixIcon: Icon(Icons.card_giftcard),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter your CNIC number';
                    }
                    if (value.length < 13) {
                      return 'Please enter a valid CNIC number';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Password Field
                TextFormField(
                  controller: _passwordController,
                  obscureText: _obscurePassword,
                  decoration: InputDecoration(
                    labelText: 'Password *',
                    hintText: 'Create a strong password',
                    prefixIcon: Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscurePassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () {
                        setState(() {
                          _obscurePassword = !_obscurePassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please enter a password';
                    }
                    if (value.length < 6) {
                      return 'Password must be at least 6 characters';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Confirm Password Field
                TextFormField(
                  controller: _confirmPasswordController,
                  obscureText: _obscureConfirmPassword,
                  decoration: InputDecoration(
                    labelText: 'Confirm Password *',
                    hintText: 'Confirm your password',
                    prefixIcon: Icon(Icons.lock),
                    suffixIcon: IconButton(
                      icon: Icon(_obscureConfirmPassword ? Icons.visibility : Icons.visibility_off),
                      onPressed: () {
                        setState(() {
                          _obscureConfirmPassword = !_obscureConfirmPassword;
                        });
                      },
                    ),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (value) {
                    if (value == null || value.isEmpty) {
                      return 'Please confirm your password';
                    }
                    if (value != _passwordController.text) {
                      return 'Passwords do not match';
                    }
                    return null;
                  },
                ),
                SizedBox(height: 24),

                // Next Button
                ElevatedButton(
                  onPressed: _isLoading ? null : _navigateToLocation,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: _isLoading
                      ? SizedBox(
                          height: 20,
                          width: 20,
                          child: CircularProgressIndicator(
                            valueColor: AlwaysStoppedAnimation<Color>(AppColors.onPrimary),
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Next: Add Location',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: AppColors.onPrimary,
                          ),
                        ),
                ),

                SizedBox(height: 16),
                Text(
                  'Already have an account? Login',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    color: AppColors.onBackground.withOpacity(0.6),
                  ),
                ),
                SizedBox(height: 40),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
