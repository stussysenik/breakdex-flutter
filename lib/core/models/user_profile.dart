import 'dart:convert';

/// Private per-user profile. The Appwrite row uses the standard sync envelope:
/// `id`, `userId`, `updatedAt`, `clientOpId`, and a `payload` holding only the
/// two nullable fields below. No field is visible to another user.
class ProfileData {
  const ProfileData({
    required this.id,
    required this.userId,
    required this.updatedAt,
    required this.clientOpId,
    this.displayName,
    this.avatarUrl,
  });

  final String id;
  final String userId;
  final DateTime updatedAt;
  final String clientOpId;
  final String? displayName;
  final String? avatarUrl;

  String get payload => jsonEncode(<String, dynamic>{
        'displayName': displayName,
        'avatarUrl': avatarUrl,
      });

  factory ProfileData.fromPayload({
    required final String id,
    required final String userId,
    required final DateTime updatedAt,
    required final String clientOpId,
    required final String payload,
  }) {
    final decoded = jsonDecode(payload) as Map<String, dynamic>;
    return ProfileData(
      id: id,
      userId: userId,
      updatedAt: updatedAt,
      clientOpId: clientOpId,
      displayName: decoded['displayName'] as String?,
      avatarUrl: decoded['avatarUrl'] as String?,
    );
  }

  ProfileData copyWith({
    final String? displayName,
    final String? avatarUrl,
    final DateTime? updatedAt,
    final String? clientOpId,
  }) =>
      ProfileData(
        id: id,
        userId: userId,
        updatedAt: updatedAt ?? this.updatedAt,
        clientOpId: clientOpId ?? this.clientOpId,
        displayName: displayName ?? this.displayName,
        avatarUrl: avatarUrl ?? this.avatarUrl,
      );

  /// Record-level LWW: a strictly newer clock wins; an equal clock with a
  /// different `clientOpId` is a duplicate write and is ignored.
  bool winsOver(final ProfileData other) =>
      updatedAt.isAfter(other.updatedAt);
}
