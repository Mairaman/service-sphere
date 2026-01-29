import 'user_model.dart';

class ProviderModel extends UserModel {
  String? serviceDescription;
  List<String>? availability;

  ProviderModel({
    required String id,
    required String fullName,
    required String email,
    required String phone,
    required String cnic,
    String? serviceDescription,
    List<Map<String, dynamic>>? portfolio,
    List<String>? availability,
    List<String> serviceAreas = const [],
    double? latitude,
    double? longitude,
    bool isAvailable = true,
    double totalEarnings = 0.0,
    double rating = 0.0,
    int totalJobs = 0,
    String? address,
    bool isVerified = false,
    String? profilePicture,
    bool locationEnabled = true,
    })  : serviceDescription = serviceDescription,
      availability = availability ?? ['9 AM - 6 PM'],
        super(
          id: id,
          fullName: fullName,
          email: email,
          phone: phone,
          userType: 'provider',
          cnic: cnic,
          rating: rating,
          totalJobs: totalJobs,
          address: address,
          createdAt: DateTime.now(),
          isVerified: isVerified,
          profilePicture: profilePicture,
          latitude: latitude,
          longitude: longitude,
          locationEnabled: locationEnabled,
          isAvailable: isAvailable,
          totalEarnings: totalEarnings,
          portfolio: portfolio,
          serviceAreas: serviceAreas,
        );

  @override
  Map<String, dynamic> toJson() {
    Map<String, dynamic> json = super.toJson();
    json.addAll({
      'serviceDescription': serviceDescription,
      'availability': availability ?? ['9 AM - 6 PM'],
    });
    return json;
  }
}