class FrappeLeadPayload {
  final String? leadName;
  final String? jobTitle;
  final String? organization;
  final String? email;
  final String? mobileNo;
  final String? phone;
  final String? website;
  final String? city;
  final String? state;
  final String? country;
  final String? source;
  final String? customLinkedin;
  final String? customCardFrontImage;
  final String? customCardBackImage;

  const FrappeLeadPayload({
    required this.leadName,
    required this.jobTitle,
    required this.organization,
    required this.email,
    required this.mobileNo,
    required this.phone,
    required this.website,
    required this.city,
    required this.state,
    required this.country,
    this.source = 'Business Card',
    required this.customLinkedin,
    required this.customCardFrontImage,
    required this.customCardBackImage,
  });

  Map<String, dynamic> toJson() {
    return {
      'lead_name': leadName,
      'job_title': jobTitle,
      'organization': organization,
      'email': email,
      'mobile_no': mobileNo,
      'phone': phone,
      'website': website,
      'city': city,
      'state': state,
      'country': country,
      'source': source,
      'custom_linkedin': customLinkedin,
      'custom_card_front_image': customCardFrontImage,
      'custom_card_back_image': customCardBackImage,
    }..removeWhere((k, v) => v == null || (v is String && v.trim().isEmpty));
  }
}

