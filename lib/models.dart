// lib/models.dart

enum ContentStatus {
  idea,
  scripted,
  shot,
  editing,
  edited,
  scheduled,
  live,
  published, // NEW: Alias for live/historical
  completed, // New final state
  onHold,
}

enum ContentType {
  short,
  reel,
  longForm,
  thread,
  post,
}

enum PlatformType {
  youtube,
  instagram,
  x,
  linkedin,
}

enum PlaylistIntentType {
  series,
  funnel,
  campaign,
  course,
}

enum OrderStrategy {
  manual,
  auto,
}

enum SyncStatus {
  pending,
  success,
  failed,
  stale,
}

class PlaylistItemRef {
  final String contentId;
  int sequenceIndex; // Advisory, reconciled from Playlist

  PlaylistItemRef({required this.contentId, required this.sequenceIndex});

  Map<String, dynamic> toJson() => {
    'contentId': contentId,
    'sequenceIndex': sequenceIndex,
  };

  factory PlaylistItemRef.fromJson(Map<String, dynamic> json) {
    return PlaylistItemRef(
      contentId: json['contentId'] ?? '',
      sequenceIndex: json['sequenceIndex'] ?? 0,
    );
  }
}

class PlaylistMembership {
  final String playlistId;
  int sequenceIndex; // Advisory

  PlaylistMembership({required this.playlistId, required this.sequenceIndex});

  Map<String, dynamic> toJson() => {
    'playlistId': playlistId,
    'sequenceIndex': sequenceIndex,
  };

  factory PlaylistMembership.fromJson(Map<String, dynamic> json) {
    return PlaylistMembership(
      playlistId: json['playlistId'] ?? '',
      sequenceIndex: json['sequenceIndex'] ?? 0,
    );
  }
}

class Playlist {
  final String id;
  final String title;
  final String description;
  final String? coverAsset;
  final PlaylistIntentType intentType;
  final OrderStrategy orderStrategy;
  final List<PlaylistItemRef> items; // Canonical ordering
  final Map<String, String?> platformBindings; // platformName -> externalId
  final Map<String, SyncStatus> syncStatuses; // platformName -> status
  final Map<String, dynamic>? episodicMetadata;
  final String accountId;
  final DateTime createdAt;
  final DateTime updatedAt;

  Playlist({
    required this.id,
    required this.title,
    this.description = '',
    this.coverAsset,
    this.intentType = PlaylistIntentType.series,
    this.orderStrategy = OrderStrategy.manual,
    List<PlaylistItemRef>? items,
    Map<String, String?>? platformBindings,
    Map<String, SyncStatus>? syncStatuses,
    this.episodicMetadata,
    required this.accountId,
    required this.createdAt,
    required this.updatedAt,
  }) : items = items ?? [],
       platformBindings = platformBindings ?? {},
       syncStatuses = syncStatuses ?? {};

  Map<String, dynamic> toJson() => {
    'id': id,
    'title': title,
    'description': description,
    'coverAsset': coverAsset,
    'intentType': intentType.index,
    'orderStrategy': orderStrategy.index,
    'items': items.map((e) => e.toJson()).toList(),
    'platformBindings': platformBindings,
    'syncStatuses': syncStatuses.map((k, v) => MapEntry(k, v.index)),
    'episodicMetadata': episodicMetadata,
    'accountId': accountId,
    'createdAt': createdAt.toIso8601String(),
    'updatedAt': updatedAt.toIso8601String(),
  };

  factory Playlist.fromJson(Map<String, dynamic> json) {
    return Playlist(
      id: json['id'] ?? '',
      title: json['title'] ?? '',
      description: json['description'] ?? '',
      coverAsset: json['coverAsset'],
      intentType: PlaylistIntentType.values[json['intentType'] ?? 0],
      orderStrategy: OrderStrategy.values[json['orderStrategy'] ?? 0],
      items: (json['items'] as List?)?.map((e) => PlaylistItemRef.fromJson(e)).toList() ?? [],
      platformBindings: (json['platformBindings'] as Map<String, dynamic>?)?.cast<String, String?>(),
      syncStatuses: (json['syncStatuses'] as Map<String, dynamic>?)?.map((k, v) => MapEntry(k, SyncStatus.values[v is int ? v : int.tryParse(v.toString()) ?? 0])),
      episodicMetadata: json['episodicMetadata'],
      accountId: json['accountId'] ?? '',
      createdAt: DateTime.parse(json['createdAt']),
      updatedAt: DateTime.parse(json['updatedAt']),
    );
  }

  Playlist copyWith({
    String? title,
    String? description,
    String? coverAsset,
    PlaylistIntentType? intentType,
    OrderStrategy? orderStrategy,
    List<PlaylistItemRef>? items,
    Map<String, String?>? platformBindings,
    Map<String, SyncStatus>? syncStatuses,
    Map<String, dynamic>? episodicMetadata,
    DateTime? updatedAt,
  }) {
    return Playlist(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      coverAsset: coverAsset ?? this.coverAsset,
      intentType: intentType ?? this.intentType,
      orderStrategy: orderStrategy ?? this.orderStrategy,
      items: items ?? this.items,
      platformBindings: platformBindings ?? this.platformBindings,
      syncStatuses: syncStatuses ?? this.syncStatuses,
      episodicMetadata: episodicMetadata ?? this.episodicMetadata,
      accountId: accountId,
      createdAt: createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}

// ScriptType is now a list of strings managed dynamically, not a fixed enum.
class ScriptTypes {
  static const String qna = "Q&A Type";
  static const String rolePlay = "Two Person (Role-play)";
  static const String personalExperience = "Personal Experience";
  static const String trending = "Trending";
  static const String reaction = "Reaction";
  static const String viralFormat = "Format into Virality";
  static const String newIdea = "New Idea";
  
  static const List<String> defaults = [
    qna, rolePlay, personalExperience, trending, reaction, viralFormat, newIdea
  ];
}


class Account {
  final String id;
  final String name;
  final String description; // Detailed context for AI
  final List<PlatformType> enabledPlatforms;

  Account({
    required this.id,
    required this.name,
    this.description = '',
    required this.enabledPlatforms,
  });

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'description': description,
    'enabledPlatforms': enabledPlatforms.map((e) => e.index).toList(),
  };

  factory Account.fromJson(Map<String, dynamic> json) {
    return Account(
      id: json['id'],
      name: json['name'],
      description: json['description'] ?? '',
      enabledPlatforms: (json['enabledPlatforms'] as List).map((e) => PlatformType.values[e]).toList(),
    );
  }
}

class Platform {
  final String id;
  final String accountId;
  final PlatformType type;
  final Map<ContentStatus, int> statusCounts;

  Platform({
    required this.id,
    required this.accountId,
    required this.type,
    required this.statusCounts,
  });

  String get displayName {
    switch (type) {
      case PlatformType.youtube: return 'YouTube';
      case PlatformType.instagram: return 'Instagram';
      case PlatformType.x: return 'X';
      case PlatformType.linkedin: return 'LinkedIn';
    }
  }
}

class ContentMetadata {
  String title; // YouTube/LinkedIn
  String caption; // Insta/X/LinkedIn
  String tags; // YouTube
  String pinnedComment; // All
  DateTime? scheduledDate; // Per-platform schedule
  String thumbnailLocation; // Path or URL to thumbnail image
  String longFormPrompt; // AI Prompt for Long Form (e.g. Thumbnail)
  String shortFormPrompt; // AI Prompt for Short Form (e.g. Thumbnail)
  String metadataPrompt; // AI Prompt used for Metadata generation

  ContentMetadata({
    this.title = '',
    this.caption = '',
    this.tags = '',
    this.pinnedComment = '',
    this.scheduledDate,
    this.thumbnailLocation = '',
    this.longFormPrompt = '',
    this.shortFormPrompt = '',
    this.metadataPrompt = '',
  });

  Map<String, dynamic> toJson() => {
    'title': title,
    'caption': caption,
    'tags': tags,
    'pinnedComment': pinnedComment,
    'scheduledDate': scheduledDate?.toIso8601String(),
    'thumbnailLocation': thumbnailLocation,
    'longFormPrompt': longFormPrompt,
    'shortFormPrompt': shortFormPrompt,
    'metadataPrompt': metadataPrompt,
  };

  factory ContentMetadata.fromJson(Map<String, dynamic> json) {
    return ContentMetadata(
      title: json['title'] ?? '',
      caption: json['caption'] ?? '',
      tags: json['tags'] ?? '',
      pinnedComment: json['pinnedComment'] ?? '',
      scheduledDate: json['scheduledDate'] != null ? DateTime.parse(json['scheduledDate']) : null,
      thumbnailLocation: json['thumbnailLocation'] ?? '',
      longFormPrompt: json['longFormPrompt'] ?? json['thumbnailPrompt'] ?? '', // Migrate old key
      shortFormPrompt: json['shortFormPrompt'] ?? '',
      metadataPrompt: json['metadataPrompt'] ?? '',
    );
  }
}

class ContentItem {
  final String id;
  final String accountId;
  final PlatformType platform;
  final ContentType type;
  ContentStatus status;
  final String title;
  String? notes;
  String? script;
  String? scriptType;
  Map<String, bool>? shootingChecklist;
  Map<String, bool>? editingChecklist;
  Map<String, bool>? liveChecklist;
  Map<String, String>? liveRemarks;
  String? closingRemarks; // NEW: Post-completion notes
  final List<PlaylistMembership> playlistMembership; // Backward compatible

  
  // Specific Metadata per Platform
  // Key: PlatformType.index
  final Map<PlatformType, ContentMetadata> platformMetadata;

  final DateTime updatedAt;
  final DateTime? scheduledDate;

  ContentItem({
    required this.id,
    required this.accountId,
    required this.platform,
    required this.type,
    this.status = ContentStatus.idea,
    required this.title,
    this.notes,
    this.script,
    this.scriptType,
    this.shootingChecklist,
    this.editingChecklist,
    this.liveChecklist,
    this.liveRemarks,
    this.closingRemarks,
    Map<PlatformType, ContentMetadata>? platformMetadata,
    required this.updatedAt,
    this.scheduledDate,
    List<PlaylistMembership>? playlistMembership,
  }) : platformMetadata = platformMetadata ?? {},
       playlistMembership = playlistMembership ?? [];

  // Helper to ensure metadata object exists
  ContentMetadata getMetadata(PlatformType type) {
    return platformMetadata.putIfAbsent(type, () => ContentMetadata());
  }

  // Helper accessor for tags to fix compilation error in PlatformDetailScreen
  String get tags {
    if (platformMetadata.containsKey(platform)) {
      return platformMetadata[platform]!.tags;
    }
    return "";
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'accountId': accountId,
      'platform': platform.index,
      'type': type.index,
      'status': status.index,
      'title': title,
      'notes': notes,
      'script': script,
      'scriptType': scriptType,
      'shootingChecklist': shootingChecklist,
      'editingChecklist': editingChecklist,
      'liveChecklist': liveChecklist,
      'liveRemarks': liveRemarks,
      'closingRemarks': closingRemarks,
      'platformMetadata': platformMetadata.map((key, value) => MapEntry(key.index.toString(), value.toJson())),
      'updatedAt': updatedAt.toIso8601String(),
      'scheduledDate': scheduledDate?.toIso8601String(),
      'playlistMembership': playlistMembership.map((e) => e.toJson()).toList(),
    };
  }

  factory ContentItem.fromJson(Map<String, dynamic> json) {
    var item = ContentItem(
      id: json['id'].toString(), // Safe cast
      accountId: json['accountId'].toString(), // Safe cast
      platform: PlatformType.values[json['platform'] is int ? json['platform'] : int.tryParse(json['platform'].toString()) ?? 0],
      type: ContentType.values[json['type'] is int ? json['type'] : int.tryParse(json['type'].toString()) ?? 0],
      status: ContentStatus.values[json['status'] is int ? json['status'] : int.tryParse(json['status'].toString()) ?? 0],
      title: json['title']?.toString() ?? '',
      notes: json['notes']?.toString(),
      script: json['script']?.toString(),
      scriptType: json['scriptType']?.toString(), // Handle int/enum overlap
      shootingChecklist: json['shootingChecklist'] != null ? Map<String, bool>.from(json['shootingChecklist']) : null,
      editingChecklist: json['editingChecklist'] != null ? Map<String, bool>.from(json['editingChecklist']) : null,
      liveChecklist: json['liveChecklist'] != null ? Map<String, bool>.from(json['liveChecklist']) : null,
      liveRemarks: json['liveRemarks'] != null ? Map<String, String>.from(json['liveRemarks']) : null,
      closingRemarks: json['closingRemarks']?.toString(),
      updatedAt: DateTime.parse(json['updatedAt']),
      scheduledDate: json['scheduledDate'] != null ? DateTime.parse(json['scheduledDate']) : null,
      playlistMembership: (json['playlistMembership'] as List?)?.map((e) => PlaylistMembership.fromJson(e)).toList(),
    );
    
    // Deserialize Metadata
    if (json['platformMetadata'] != null) {
      final metaMap = json['platformMetadata'] as Map<String, dynamic>;
      metaMap.forEach((key, value) {
         item.platformMetadata[PlatformType.values[int.parse(key)]] = ContentMetadata.fromJson(value);
      });
    }

    // Migrate old flattened fields
    if (json.containsKey('publicationTitle') || json.containsKey('caption')) {
       if (!item.platformMetadata.containsKey(item.platform)) {
         final meta = item.getMetadata(item.platform);
         if (json['publicationTitle'] != null) meta.title = json['publicationTitle'];
         if (json['caption'] != null) meta.caption = json['caption'];
         if (json['videoTags'] != null) meta.tags = json['videoTags'];
         if (json['pinnedComment'] != null) meta.pinnedComment = json['pinnedComment'];
       }
    }
    return item;
  }

  ContentItem copyWith({
    String? id,
    String? accountId,
    PlatformType? platform,
    ContentType? type,
    ContentStatus? status,
    String? title,
    String? notes,
    String? script,
    String? scriptType,
    Map<String, bool>? shootingChecklist,
    Map<String, bool>? editingChecklist,
    Map<String, bool>? liveChecklist,
    Map<String, String>? liveRemarks,
    String? closingRemarks,
    Map<PlatformType, ContentMetadata>? platformMetadata,
    DateTime? updatedAt,
    DateTime? scheduledDate,
    List<PlaylistMembership>? playlistMembership,
  }) {
    return ContentItem(
      id: id ?? this.id,
      accountId: accountId ?? this.accountId,
      platform: platform ?? this.platform,
      type: type ?? this.type,
      status: status ?? this.status,
      title: title ?? this.title,
      notes: notes ?? this.notes,
      script: script ?? this.script,
      scriptType: scriptType ?? this.scriptType,
      shootingChecklist: shootingChecklist ?? this.shootingChecklist,
      editingChecklist: editingChecklist ?? this.editingChecklist,
      liveChecklist: liveChecklist ?? this.liveChecklist,
      liveRemarks: liveRemarks ?? this.liveRemarks,
      closingRemarks: closingRemarks ?? this.closingRemarks,
      platformMetadata: platformMetadata ?? this.platformMetadata,
      updatedAt: updatedAt ?? this.updatedAt,
      scheduledDate: scheduledDate ?? this.scheduledDate,
      playlistMembership: playlistMembership ?? this.playlistMembership,
    );
  }
  String formattedDate(DateTime d) {
    return "${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}";
  }
}
