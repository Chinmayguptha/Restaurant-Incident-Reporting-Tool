class Incident {
  const Incident({
    required this.id,
    required this.title,
    required this.description,
    required this.category,
    required this.storeId,
    required this.storeName,
    required this.severity,
    required this.occurredAt,
    required this.status,
    required this.reportedBy,
    required this.reportedByName,
    required this.createdAt,
    required this.updatedAt,
    this.imageUrls = const [],
    this.aiSummary,
    this.aiSuggestedCategory,
    this.aiSuggestedSeverity,
    this.searchTerms = '',
  });

  final String id;
  final String title;
  final String description;
  final String category;
  final String storeId;
  final String storeName;
  final String severity;
  final DateTime occurredAt;
  final String status;
  final String reportedBy;
  final String reportedByName;
  final DateTime createdAt;
  final DateTime updatedAt;
  final List<String> imageUrls;
  final String? aiSummary;
  final String? aiSuggestedCategory;
  final String? aiSuggestedSeverity;
  final String searchTerms;

  factory Incident.fromJson(Map<String, dynamic> json) {
    return Incident(
      id: json['id'] as String,
      title: json['title'] as String? ?? '',
      description: json['description'] as String? ?? '',
      category: json['category'] as String? ?? 'Other',
      storeId: json['store_id'] as String? ?? '',
      storeName: json['store_name'] as String? ?? '',
      severity: json['severity'] as String? ?? 'Low',
      occurredAt: DateTime.parse(json['occurred_at'] as String),
      status: json['status'] as String? ?? 'Open',
      reportedBy: json['reported_by'] as String? ?? '',
      reportedByName: json['reported_by_name'] as String? ?? '',
      createdAt: DateTime.parse(json['created_at'] as String),
      updatedAt: DateTime.parse(json['updated_at'] as String),
      imageUrls: List<String>.from(json['image_urls'] as List? ?? []),
      aiSummary: json['ai_summary'] as String?,
      aiSuggestedCategory: json['ai_suggested_category'] as String?,
      aiSuggestedSeverity: json['ai_suggested_severity'] as String?,
      searchTerms: json['search_terms'] as String? ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'title': title,
      'description': description,
      'category': category,
      'store_id': storeId,
      'store_name': storeName,
      'severity': severity,
      'occurred_at': occurredAt.toIso8601String(),
      'status': status,
      'reported_by': reportedBy,
      'reported_by_name': reportedByName,
      'image_urls': imageUrls,
      if (aiSummary != null) 'ai_summary': aiSummary,
      if (aiSuggestedCategory != null) 'ai_suggested_category': aiSuggestedCategory,
      if (aiSuggestedSeverity != null) 'ai_suggested_severity': aiSuggestedSeverity,
      'search_terms': searchTerms,
    };
  }

  Incident copyWith({
    String? status,
    DateTime? updatedAt,
    String? aiSummary,
  }) {
    return Incident(
      id: id,
      title: title,
      description: description,
      category: category,
      storeId: storeId,
      storeName: storeName,
      severity: severity,
      occurredAt: occurredAt,
      status: status ?? this.status,
      reportedBy: reportedBy,
      reportedByName: reportedByName,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      imageUrls: imageUrls,
      aiSummary: aiSummary ?? this.aiSummary,
      aiSuggestedCategory: aiSuggestedCategory,
      aiSuggestedSeverity: aiSuggestedSeverity,
      searchTerms: searchTerms,
    );
  }
}
