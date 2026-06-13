import 'package:flutter_test/flutter_test.dart';
import 'package:pro_marketplace/data/models/profile.dart';

/// Tests for AuthRepository business logic.
/// (Full integration tests require Supabase; these test the model layer)
void main() {
  group('Profile Layer A/B Logic', () {
    test('isLayerA returns true when licenseNo is present', () {
      final profile = Profile.fromJson({
        'id': 'u1',
        'display_name': 'Felix',
        'is_host': true,
        'license_no': 'HK-BAR-2018-1234',
        'license_authority': 'Hong Kong Bar Association',
        'is_verified': true,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.isLayerA, true);
    });

    test('isLayerA returns false when licenseNo is null', () {
      final profile = Profile.fromJson({
        'id': 'u2',
        'display_name': 'Marcus',
        'is_host': true,
        'is_verified': false,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.isLayerA, false);
    });

    test('isLayerA returns false when licenseNo is empty string', () {
      final profile = Profile.fromJson({
        'id': 'u3',
        'display_name': 'Test',
        'is_host': true,
        'license_no': '',
        'is_verified': false,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.isLayerA, false);
    });

    test('verified Layer A profile shows correct badge data', () {
      final profile = Profile.fromJson({
        'id': 'u4',
        'display_name': 'Sarah',
        'is_host': true,
        'license_no': 'ARB-HK-0451',
        'license_authority': 'Architects Registration Board',
        'is_verified': true,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      expect(profile.isLayerA, true);
      expect(profile.isVerified, true);
      expect(profile.licenseAuthority, 'Architects Registration Board');
    });
  });

  group('Profile copyWith', () {
    test('copyWith preserves unchanged fields', () {
      final original = Profile.fromJson({
        'id': 'u1',
        'display_name': 'Original Name',
        'bio': 'Original bio',
        'is_host': true,
        'is_verified': false,
        'created_at': '2024-01-01T00:00:00.000Z',
      });

      final updated = original.copyWith(displayName: 'Updated Name');

      expect(updated.displayName, 'Updated Name');
      expect(updated.bio, 'Original bio');
      expect(updated.isHost, true);
      expect(updated.id, 'u1');
    });
  });
}
