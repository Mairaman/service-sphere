import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:service_sphere/providers/user_provider.dart';
import 'package:service_sphere/utils/colors.dart';

class AvailabilitySwitch extends StatefulWidget {
  final Function(bool)? onChanged;
  final bool initialValue;

  const AvailabilitySwitch({
    Key? key,
    this.onChanged,
    this.initialValue = true,
  }) : super(key: key);

  @override
  _AvailabilitySwitchState createState() => _AvailabilitySwitchState();
}

class _AvailabilitySwitchState extends State<AvailabilitySwitch> {
  late bool _isAvailable;

  @override
  void initState() {
    super.initState();
    _isAvailable = widget.initialValue;
  }

  Future<void> _toggleAvailability(bool value) async {
    setState(() {
      _isAvailable = value;
    });

    try {
      final userProvider = Provider.of<UserProvider>(context, listen: false);
      final user = userProvider.currentUser;
      
      if (user != null) {
        user.isAvailable = value;
        await userProvider.updateUser(user);
      }

      widget.onChanged?.call(value);

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            value ? 'You are now available for work' : 'You are now unavailable',
          ),
          backgroundColor: value ? Colors.green : Colors.orange,
        ),
      );
    } catch (e) {
      setState(() {
        _isAvailable = !value; // Revert on error
      });
      
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Failed to update availability: $e'),
          backgroundColor: Colors.red,
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Card(
      elevation: 2,
      child: Padding(
        padding: EdgeInsets.all(16),
        child: Row(
          mainAxisAlignment: MainAxisAlignment.spaceBetween,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Availability',
                    style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.bold,
                      color: AppColors.onBackground,
                    ),
                  ),
                  SizedBox(height: 4),
                  Text(
                    _isAvailable
                        ? 'You are available for new jobs'
                        : 'You are not accepting new jobs',
                    style: TextStyle(
                      fontSize: 12,
                      color: AppColors.secondary,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: _isAvailable,
              onChanged: _toggleAvailability,
              activeColor: AppColors.primary,
              activeTrackColor: AppColors.primary.withOpacity(0.5),
            ),
          ],
        ),
      ),
    );
  }
}
