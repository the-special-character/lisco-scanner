class FrappeContactPayload {
  final String? firstName;
  final String? lastName;
  final String? designation;
  final String? companyName;
  final String? email;
  final String? mobilePhone;
  final String? workPhone;
  final String? website;
  final String? city;
  final String? state;
  final String? country;
  final String? customLinkedin;
  final String? customCardFrontImage;
  final String? customCardBackImage;

  const FrappeContactPayload({
    required this.firstName,
    required this.lastName,
    required this.designation,
    required this.companyName,
    required this.email,
    required this.mobilePhone,
    required this.workPhone,
    required this.website,
    required this.city,
    required this.state,
    required this.country,
    required this.customLinkedin,
    required this.customCardFrontImage,
    required this.customCardBackImage,
  });

  Map<String, dynamic> toJson() {
    final payload = <String, dynamic>{
      'first_name': firstName,
      'last_name': lastName,
      'designation': designation,
      'company_name': companyName,
      'website': website,
      'city': city,
      'state': state,
      'country': country,
      'custom_linkedin': customLinkedin,
      'custom_card_front_image': customCardFrontImage,
      'custom_card_back_image': customCardBackImage,
    }..removeWhere((k, v) => v == null || (v is String && v.trim().isEmpty));

    if ((email ?? '').trim().isNotEmpty) {
      payload['email_ids'] = [
        {'email_id': email, 'is_primary': 1}
      ];
    }

    final phoneNos = <Map<String, dynamic>>[];
    if ((mobilePhone ?? '').trim().isNotEmpty) {
      phoneNos.add({'phone': mobilePhone, 'is_primary_mobile_no': 1});
    }
    if ((workPhone ?? '').trim().isNotEmpty) {
      phoneNos.add({'phone': workPhone, 'is_primary_phone': 1});
    }
    if (phoneNos.isNotEmpty) payload['phone_nos'] = phoneNos;

    return payload;
  }
}

