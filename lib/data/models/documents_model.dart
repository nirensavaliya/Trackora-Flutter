class OrgFolder {
  final String id;
  final String name;
  final String description;
  final int documentCount;
  final bool allCompany;
  final List<String> departmentIds;
  final List<String> branchIds;
  final List<String> businessUnitIds;

  const OrgFolder({
    required this.id,
    required this.name,
    required this.description,
    required this.documentCount,
    required this.allCompany,
    required this.departmentIds,
    required this.branchIds,
    required this.businessUnitIds,
  });

  factory OrgFolder.fromJson(Map<String, dynamic> json) => OrgFolder(
    id: json['id']?.toString() ?? '',
    name: json['name']?.toString() ?? 'Folder',
    description: json['description']?.toString() ?? '',
    documentCount: int.tryParse('${json['documents']}') ?? 0,
    allCompany: json['allCompany'] == true,
    departmentIds: _ids(json['departmentIds']),
    branchIds: _ids(json['branchIds']),
    businessUnitIds: _ids(json['businessUnitIds']),
  );

  static List<String> _ids(dynamic value) =>
      value is List ? value.map((id) => '$id').toList() : const [];
}

class OrgDocument {
  final String id;
  final String title;
  final String folderName;
  final String description;
  final DateTime? expiresOn;
  final bool acknowledgementRequired;
  final bool allowDownload;
  final String attachmentUrl;
  final String fileSize;
  final int acknowledged;
  final int audience;

  const OrgDocument({
    required this.id,
    required this.title,
    required this.folderName,
    required this.description,
    required this.expiresOn,
    required this.acknowledgementRequired,
    required this.allowDownload,
    required this.attachmentUrl,
    required this.fileSize,
    required this.acknowledged,
    required this.audience,
  });

  /// A document stays valid through the whole of its expiry date.
  bool get isExpired {
    final date = expiresOn;
    if (date == null) return false;
    final now = DateTime.now();
    return date.isBefore(DateTime(now.year, now.month, now.day));
  }

  factory OrgDocument.fromJson(Map<String, dynamic> json) => OrgDocument(
    id: json['id']?.toString() ?? '',
    title: json['documentName']?.toString() ?? 'Document',
    folderName: json['folderName']?.toString() ?? '',
    description: json['description']?.toString() ?? '',
    expiresOn: DateTime.tryParse(json['expiresOn']?.toString() ?? ''),
    acknowledgementRequired: json['isAcknowledgementRequired'] == true,
    allowDownload: json['allowDownload'] == true,
    attachmentUrl: json['attachmentUrl']?.toString() ?? '',
    fileSize: json['attachmentFileSize']?.toString() ?? '',
    acknowledged: int.tryParse('${json['acknowledged']}') ?? 0,
    audience: int.tryParse('${json['audience']}') ?? 0,
  );
}
