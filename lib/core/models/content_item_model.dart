import 'package:cloud_firestore/cloud_firestore.dart';

enum ContentStatus {
  idea,
  scripted,
  shot,
  editing,
  edited,
  scheduled,
  live,
  onHold,
}

enum ContentType {
  short,
  reel,
  long,
  thread,
  post,
}

class ContentItem {
  final String id;
  final String userId;
  final String accountId;
  final String platformId;
  final ContentType contentType;
  final ContentStatus status;
  final String title;
  final String notes;
  final DateTime? scheduledAt;
  final DateTime createdAt;
  final DateTime updatedAt;

  ContentItem({
    required this.id,
    required this.userId,
    required this.accountId,
    required this.platformId,
    required this.contentType,
    required this.status,
    required this.title,
    required this.notes,
    this.scheduledAt,
    required this.createdAt,
    required this.updatedAt,
  });

  factory ContentItem.fromMap(Map<String, dynamic> map, String id) {
    return ContentItem(
      id: id,
      userId: map['userId'] ?? '',
      accountId: map['accountId'] ?? '',
      platformId: map['platformId'] ?? '',
      contentType: ContentType.values.firstWhere(
          (e) => e.name == (map['contentType'] ?? 'short').toString().toLowerCase(),
          orElse: () => ContentType.short),
      status: ContentStatus.values.firstWhere(
          (e) => e.name == (map['status'] ?? 'idea').toString().toLowerCase(),
          orElse: () => ContentStatus.idea),
      title: map['title'] ?? '',
      notes: map['notes'] ?? '',
      scheduledAt: (map['scheduledAt'] as Timestamp?)?.toDate(),
      createdAt: (map['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (map['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'userId': userId,
      'accountId': accountId,
      'platformId': platformId,
      'contentType': contentType.name,
      'status': status.name,
      'title': title,
      'notes': notes,
      'scheduledAt': scheduledAt != null ? Timestamp.fromDate(scheduledAt!) : null,
      'createdAt': Timestamp.fromDate(createdAt),
      'updatedAt': Timestamp.fromDate(updatedAt),
    };
  }
  
  ContentItem copyWith({
    String? id,
    String? userId,
    String? accountId,
    String? platformId,
    ContentType? contentType,
    ContentStatus? status,
    String? title,
    String? notes,
    DateTime? scheduledAt,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ContentItem(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      accountId: accountId ?? this.accountId,
      platformId: platformId ?? this.platformId,
      contentType: contentType ?? this.contentType,
      status: status ?? this.status,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      scheduledAt: scheduledAt ?? this.scheduledAt,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
