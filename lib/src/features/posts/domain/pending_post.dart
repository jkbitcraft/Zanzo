// A note saved on the device while offline, waiting to upload later.

/// Fields for one queued note (text, GPS, optional local photo path).
class PendingPost {
  PendingPost({
    required this.postId,
    required this.userId,
    required this.content,
    required this.latitude,
    required this.longitude,
    required this.createdAt,
    required this.expiresAt,
    this.locationLabel,
    this.localImagePath,
  });

  final String postId;
  final String userId;
  final String content;
  final String? locationLabel;
  final double latitude;
  final double longitude;
  final DateTime createdAt;
  final DateTime expiresAt;

  /// Copied under app documents; uploaded on sync (mobile/desktop).
  final String? localImagePath;

  Map<String, dynamic> toJson() => {
        'postId': postId,
        'userId': userId,
        'content': content,
        'locationLabel': locationLabel,
        'latitude': latitude,
        'longitude': longitude,
        'createdAt': createdAt.toIso8601String(),
        'expiresAt': expiresAt.toIso8601String(),
        'localImagePath': localImagePath,
      };

  static PendingPost fromJson(Map<String, dynamic> json) {
    return PendingPost(
      postId: json['postId'] as String,
      userId: json['userId'] as String,
      content: json['content'] as String,
      locationLabel: json['locationLabel'] as String?,
      latitude: (json['latitude'] as num).toDouble(),
      longitude: (json['longitude'] as num).toDouble(),
      createdAt: DateTime.parse(json['createdAt'] as String),
      expiresAt: DateTime.parse(json['expiresAt'] as String),
      localImagePath: json['localImagePath'] as String?,
    );
  }
}
