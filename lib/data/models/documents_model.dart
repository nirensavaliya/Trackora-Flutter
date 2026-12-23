class DocumentOption {
  final String value;
  final String label;
  final bool disabled;
  final bool required;

  const DocumentOption({
    required this.value,
    required this.label,
    required this.disabled,
    required this.required,
  });

  String get displayLabel => required ? '$label *' : label;

  factory DocumentOption.fromJson(Map<String, dynamic> json) => DocumentOption(
        value: json['value']?.toString() ?? '',
        label: json['label']?.toString() ?? '',
        disabled: json['disabled'] == true,
        required: json['required'] == true,
      );
}

class MyDocument {
  final String id;
  final String documentType;
  final String verificationStatus;
  final String documentNo;
  final String name;
  final List<String> documentUrls;
  final String dateOfBirth;
  final String gender;
  final String issueDate;
  final String expiryDate;
  final String companyName;
  final String degree;
  final String address;

  const MyDocument({
    required this.id,
    required this.documentType,
    required this.verificationStatus,
    required this.documentNo,
    required this.name,
    required this.documentUrls,
    required this.dateOfBirth,
    required this.gender,
    required this.issueDate,
    required this.expiryDate,
    required this.companyName,
    required this.degree,
    required this.address,
  });

  String get title => name.isNotEmpty ? name : documentType;

  String get subtitle {
    final parts = [
      if (documentNo.isNotEmpty) documentNo,
      if (verificationStatus.isNotEmpty) verificationStatus,
    ];
    return parts.join(' · ');
  }

  factory MyDocument.fromJson(Map<String, dynamic> json) {
    final details = json['document_details'] is Map
        ? Map<String, dynamic>.from(json['document_details'] as Map)
        : <String, dynamic>{};
    String text(String key) {
      final value = json[key] ?? details[key];
      return value?.toString() ?? '';
    }

    final urls = json['document_url'] ?? details['document_url'];
    return MyDocument(
      id: json['id']?.toString() ?? '',
      documentType: json['document_type']?.toString() ?? '',
      verificationStatus: json['verification_status']?.toString() ?? '',
      documentNo: text('document_no'),
      name: text('name'),
      documentUrls: [
        if (urls is List)
          for (final url in urls)
            if (url != null && url.toString().trim().isNotEmpty) url.toString(),
      ],
      dateOfBirth: text('date_of_birth'),
      gender: text('gender'),
      issueDate: text('issue_date'),
      expiryDate: text('expiry_date'),
      companyName: text('company_name'),
      degree: text('degree'),
      address: text('address'),
    );
  }
}

class MyLetter {
  final String id;
  final String title;
  final String date;
  final String issuedBy;

  const MyLetter({
    required this.id,
    required this.title,
    required this.date,
    required this.issuedBy,
  });

  factory MyLetter.fromJson(Map<String, dynamic> json) => MyLetter(
        id: json['id']?.toString() ?? '',
        title: json['template_name']?.toString() ?? 'Letter',
        date: json['generate_on']?.toString() ?? '',
        issuedBy: json['action_by']?.toString() ?? '',
      );
}

class LetterEmployee {
  final String id;
  final String name;
  final String code;
  final String userId;

  const LetterEmployee({
    required this.id,
    required this.name,
    required this.code,
    required this.userId,
  });

  String get label {
    if (code.isEmpty) return name;
    return '$name · $code';
  }

  factory LetterEmployee.fromJson(Map<String, dynamic> json) {
    final user = json['user'] is Map
        ? Map<String, dynamic>.from(json['user'] as Map)
        : <String, dynamic>{};
    final name = user['name']?.toString().trim() ?? '';
    return LetterEmployee(
      id: json['id']?.toString() ?? '',
      name: name.isEmpty ? 'Employee' : name,
      code: json['employeeCode']?.toString() ?? '',
      userId: json['userId']?.toString() ?? user['id']?.toString() ?? '',
    );
  }
}

class OrgDocument {
  final String id;
  final String title;
  final String category;
  final String description;
  final bool acknowledgementRequired;
  final String actionType;
  final String attachmentUrl;
  final bool allowDownload;

  const OrgDocument({
    required this.id,
    required this.title,
    required this.category,
    required this.description,
    this.acknowledgementRequired = false,
    this.actionType = '',
    this.attachmentUrl = '',
    this.allowDownload = false,
  });

  bool get isAcknowledged => actionType == 'acknowledged';
  bool get isViewed => actionType == 'viewed';
  bool get needsAction =>
      acknowledgementRequired ? !isAcknowledged : !isViewed;

  factory OrgDocument.fromJson(Map<String, dynamic> json) => OrgDocument(
        id: json['id']?.toString() ?? '',
        title: json['document_name']?.toString() ?? 'Document',
        category: json['folder_name']?.toString() ?? '',
        description: json['description']?.toString() ?? '',
        acknowledgementRequired: json['is_acknowledgement_required'] == true,
        actionType: json['action_type']?.toString() ?? '',
        attachmentUrl: json['attachment_url']?.toString() ?? '',
        allowDownload: json['allow_download'] == true,
      );
}