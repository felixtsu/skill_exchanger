import 'package:supabase_flutter/supabase_flutter.dart';
import '../models/profile.dart';

class AuthRepository {
  final SupabaseClient _client;

  AuthRepository(this._client);

  /// Returns the current session, or null if not authenticated.
  Session? get currentSession => _client.auth.currentSession;

  /// Returns the current authenticated user, or null.
  User? get currentUser => _client.auth.currentUser;

  /// Stream of auth state changes.
  Stream<AuthState> get onAuthStateChange => _client.auth.onAuthStateChange;

  /// Send a magic link to the given email.
  Future<void> signInWithOtp(String email) async {
    await _client.auth.signInWithOtp(email: email);
  }

  /// Sign in with email and password. Used by workshop demo accounts.
  Future<void> signInWithPassword(String email, String password) async {
    await _client.auth.signInWithPassword(email: email, password: password);
  }

  /// Sign out.
  Future<void> signOut() async {
    await _client.auth.signOut();
  }

  /// Get the current user's profile.
  Future<Profile?> getCurrentProfile() async {
    final user = currentUser;
    if (user == null) return null;

    final res = await _client
        .from('profiles')
        .select()
        .eq('id', user.id)
        .maybeSingle();
    if (res == null) return null;
    return Profile.fromJson(res);
  }

  /// Create or update a profile after auth.
  Future<Profile> upsertProfile({
    required String id,
    required String displayName,
    String? bio,
    String? avatarUrl,
    bool isHost = true,
    String? licenseNo,
    String? licenseAuthority,
  }) async {
    final data = {
      'id': id,
      'display_name': displayName,
      'bio': bio,
      'avatar_url': avatarUrl,
      'is_host': isHost,
      'license_no': licenseNo,
      'license_authority': licenseAuthority,
      'is_verified': false,
    };

    final res = await _client.from('profiles').upsert(data).select().single();
    return Profile.fromJson(res);
  }

  /// Update profile.
  Future<Profile> updateProfile({
    required String id,
    String? displayName,
    String? bio,
    String? avatarUrl,
    bool? isHost,
    String? licenseNo,
    String? licenseAuthority,
  }) async {
    final data = <String, dynamic>{};
    if (displayName != null) data['display_name'] = displayName;
    if (bio != null) data['bio'] = bio;
    if (avatarUrl != null) data['avatar_url'] = avatarUrl;
    if (isHost != null) data['is_host'] = isHost;
    if (licenseNo != null) data['license_no'] = licenseNo;
    if (licenseAuthority != null) data['license_authority'] = licenseAuthority;

    final res = await _client
        .from('profiles')
        .update(data)
        .eq('id', id)
        .select()
        .single();
    return Profile.fromJson(res);
  }

  /// Get a profile by ID.
  Future<Profile?> getProfile(String id) async {
    final res = await _client
        .from('profiles')
        .select()
        .eq('id', id)
        .maybeSingle();
    if (res == null) return null;
    return Profile.fromJson(res);
  }
}
