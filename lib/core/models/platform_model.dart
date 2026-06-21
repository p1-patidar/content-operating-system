class PlatformModel {
  final String id;
  final String accountId;
  final String name; // YouTube, Instagram, X, LinkedIn
  final bool enabled;

  PlatformModel({
    required this.id,
    required this.accountId,
    required this.name,
    required this.enabled,
  });

  factory PlatformModel.fromMap(Map<String, dynamic> map, String id) {
    return PlatformModel(
      id: id,
      accountId: map['accountId'] ?? '',
      name: map['name'] ?? '',
      enabled: map['enabled'] ?? true,
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'accountId': accountId,
      'name': name,
      'enabled': enabled,
    };
  }
}
