class ExtractedField {
  final String label;
  final String? value;
  final double confidence;

  const ExtractedField({
    required this.label,
    required this.value,
    required this.confidence,
  });

  bool get isLowConfidence => confidence < 0.6;

  ExtractedField copyWith({String? value, double? confidence}) {
    return ExtractedField(
      label: label,
      value: value ?? this.value,
      confidence: confidence ?? this.confidence,
    );
  }
}

class ExtractedCardData {
  final ExtractedField fullName;
  final ExtractedField jobTitle;
  final ExtractedField company;
  final ExtractedField email;
  final ExtractedField mobilePhone;
  final ExtractedField workPhone;
  final ExtractedField website;
  final ExtractedField linkedin;
  final ExtractedField address;
  final ExtractedField city;
  final ExtractedField state;
  final ExtractedField country;
  final ExtractedField postalCode;

  final double overallConfidence;

  const ExtractedCardData({
    required this.fullName,
    required this.jobTitle,
    required this.company,
    required this.email,
    required this.mobilePhone,
    required this.workPhone,
    required this.website,
    required this.linkedin,
    required this.address,
    required this.city,
    required this.state,
    required this.country,
    required this.postalCode,
    required this.overallConfidence,
  });

  List<ExtractedField> get allFields => [
        fullName,
        jobTitle,
        company,
        email,
        mobilePhone,
        workPhone,
        website,
        linkedin,
        address,
        city,
        state,
        country,
        postalCode,
      ];

  static ExtractedCardData empty() {
    return ExtractedCardData(
      fullName: const ExtractedField(label: 'Full name', value: null, confidence: 0),
      jobTitle: const ExtractedField(label: 'Job title', value: null, confidence: 0),
      company: const ExtractedField(label: 'Company', value: null, confidence: 0),
      email: const ExtractedField(label: 'Email', value: null, confidence: 0),
      mobilePhone: const ExtractedField(label: 'Mobile phone', value: null, confidence: 0),
      workPhone: const ExtractedField(label: 'Work phone', value: null, confidence: 0),
      website: const ExtractedField(label: 'Website', value: null, confidence: 0),
      linkedin: const ExtractedField(label: 'LinkedIn', value: null, confidence: 0),
      address: const ExtractedField(label: 'Address', value: null, confidence: 0),
      city: const ExtractedField(label: 'City', value: null, confidence: 0),
      state: const ExtractedField(label: 'State', value: null, confidence: 0),
      country: const ExtractedField(label: 'Country', value: null, confidence: 0),
      postalCode: const ExtractedField(label: 'Postal code', value: null, confidence: 0),
      overallConfidence: 0,
    );
  }

  ExtractedCardData copyWith({
    ExtractedField? fullName,
    ExtractedField? jobTitle,
    ExtractedField? company,
    ExtractedField? email,
    ExtractedField? mobilePhone,
    ExtractedField? workPhone,
    ExtractedField? website,
    ExtractedField? linkedin,
    ExtractedField? address,
    ExtractedField? city,
    ExtractedField? state,
    ExtractedField? country,
    ExtractedField? postalCode,
    double? overallConfidence,
  }) {
    return ExtractedCardData(
      fullName: fullName ?? this.fullName,
      jobTitle: jobTitle ?? this.jobTitle,
      company: company ?? this.company,
      email: email ?? this.email,
      mobilePhone: mobilePhone ?? this.mobilePhone,
      workPhone: workPhone ?? this.workPhone,
      website: website ?? this.website,
      linkedin: linkedin ?? this.linkedin,
      address: address ?? this.address,
      city: city ?? this.city,
      state: state ?? this.state,
      country: country ?? this.country,
      postalCode: postalCode ?? this.postalCode,
      overallConfidence: overallConfidence ?? this.overallConfidence,
    );
  }
}

