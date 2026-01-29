import 'package:flutter/material.dart';
import '../../utils/colors.dart';

class LocationScreen extends StatefulWidget {
  final bool isProvider;
  const LocationScreen({Key? key, this.isProvider = false}) : super(key: key);

  @override
  State<LocationScreen> createState() => _LocationScreenState();
}

class _LocationScreenState extends State<LocationScreen> {
  final _formKey = GlobalKey<FormState>();
  final _latController = TextEditingController();
  final _lngController = TextEditingController();
  final _addressController = TextEditingController();
  
  double? _selectedLat;
  double? _selectedLng;

  @override
  void dispose() {
    _latController.dispose();
    _lngController.dispose();
    _addressController.dispose();
    super.dispose();
  }

  void _useDefaultLocation() {
    // Default to Islamabad center if needed later
    setState(() {
      _latController.text = '33.6844';
      _lngController.text = '73.0479';
      _selectedLat = 33.6844;
      _selectedLng = 73.0479;
    });
  }

  void _setCustomLocation() {
    if (_latController.text.isNotEmpty && _lngController.text.isNotEmpty) {
      final lat = double.tryParse(_latController.text);
      final lng = double.tryParse(_lngController.text);
      if (lat != null && lng != null) {
        setState(() {
          _selectedLat = lat;
          _selectedLng = lng;
        });
      }
    }
  }

  void _submit() {
    if (_formKey.currentState?.validate() ?? false) {
      final latitude = double.tryParse(_latController.text.trim());
      final longitude = double.tryParse(_lngController.text.trim());
      final address = _addressController.text.trim();

      if (latitude == null || longitude == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: const Text('Please enter valid coordinates'),
            backgroundColor: AppColors.error,
          ),
        );
        return;
      }

      Navigator.of(context).pop({
        'latitude': latitude,
        'longitude': longitude,
        'address': address,
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(widget.isProvider ? 'Provider Location' : 'Your Location'),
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
                  'Set Your Location',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: AppColors.onBackground,
                  ),
                ),
                SizedBox(height: 8),
                Text(
                  'Step 2 of ${widget.isProvider ? 3 : 2}: Add your location and address',
                  style: TextStyle(
                    fontSize: 12,
                    color: AppColors.onBackground.withOpacity(0.6),
                  ),
                ),
                SizedBox(height: 24),

                // Quick Action Buttons
                Row(
                  children: [
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _useDefaultLocation,
                        icon: Icon(Icons.location_on),
                        label: const Text('Use Current'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          side: BorderSide(color: AppColors.primary),
                        ),
                      ),
                    ),
                    SizedBox(width: 12),
                    Expanded(
                      child: OutlinedButton.icon(
                        onPressed: _setCustomLocation,
                        icon: Icon(Icons.place),
                        label: const Text('Set on Map'),
                        style: OutlinedButton.styleFrom(
                          foregroundColor: AppColors.secondaryVariant,
                          side: BorderSide(color: AppColors.secondaryVariant),
                        ),
                      ),
                    ),
                  ],
                ),
                SizedBox(height: 24),

                // Map Preview (Placeholder)
                Container(
                  height: 200,
                  decoration: BoxDecoration(
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                    color: Colors.grey[100],
                  ),
                  child: Center(
                    child: Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(Icons.map, size: 48, color: Colors.grey[400]),
                        SizedBox(height: 8),
                        Text(
                          'Location Preview',
                          style: TextStyle(color: Colors.grey[600]),
                        ),
                        if (_selectedLat != null && _selectedLng != null)
                          Padding(
                            padding: const EdgeInsets.only(top: 8),
                            child: Text(
                              'Lat: $_selectedLat, Lng: $_selectedLng',
                              style: TextStyle(
                                fontSize: 12,
                                color: AppColors.primary,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Latitude Input
                TextFormField(
                  controller: _latController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Latitude *',
                    hintText: 'e.g., 33.6844',
                    prefixIcon: Icon(Icons.location_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter latitude';
                    if (double.tryParse(v) == null) return 'Invalid number';
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Longitude Input
                TextFormField(
                  controller: _lngController,
                  keyboardType: TextInputType.numberWithOptions(decimal: true),
                  decoration: InputDecoration(
                    labelText: 'Longitude *',
                    hintText: 'e.g., 73.0479',
                    prefixIcon: Icon(Icons.location_on),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter longitude';
                    if (double.tryParse(v) == null) return 'Invalid number';
                    return null;
                  },
                ),
                SizedBox(height: 16),

                // Address Input
                TextFormField(
                  controller: _addressController,
                  decoration: InputDecoration(
                    labelText: 'Street Address / Area Name *',
                    hintText: 'e.g., G-11 Markaz, Islamabad',
                    prefixIcon: Icon(Icons.home),
                    border: OutlineInputBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                    contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                  ),
                  maxLines: 2,
                  validator: (v) {
                    if (v == null || v.isEmpty) return 'Enter an address or place name';
                    return null;
                  },
                ),
                SizedBox(height: 24),

                // Info Box
                Container(
                  padding: EdgeInsets.all(12),
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(8),
                    border: Border.all(color: AppColors.primary.withOpacity(0.3)),
                  ),
                  child: Text(
                    '💡 Tip: You can find coordinates on Google Maps or use your current location. The map feature for visual selection will be available in a future update.',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.onBackground,
                    ),
                  ),
                ),
                SizedBox(height: 24),

                // Submit Button
                ElevatedButton(
                  onPressed: _submit,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    padding: EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(8),
                    ),
                  ),
                  child: Text(
                    widget.isProvider ? 'Next: Add Services' : 'Complete Registration',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                      color: AppColors.onPrimary,
                    ),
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
