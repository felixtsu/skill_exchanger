import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import '../data/repositories/auth_repository.dart';
import '../data/repositories/listing_repository.dart';
import '../data/repositories/order_repository.dart';
import '../data/repositories/order_message_repository.dart';
import '../data/repositories/review_repository.dart';
import '../data/repositories/payout_repository.dart';
import '../data/models/profile.dart';

/// Supabase client provider
final supabaseProvider = Provider<SupabaseClient>((ref) {
  return Supabase.instance.client;
});

/// Auth repository provider
final authRepositoryProvider = Provider<AuthRepository>((ref) {
  return AuthRepository(ref.watch(supabaseProvider));
});

/// Listing repository provider
final listingRepositoryProvider = Provider<ListingRepository>((ref) {
  return ListingRepository(ref.watch(supabaseProvider));
});

/// Order repository provider
final orderRepositoryProvider = Provider<OrderRepository>((ref) {
  return OrderRepository(ref.watch(supabaseProvider));
});

final orderMessageRepositoryProvider = Provider<OrderMessageRepository>((ref) {
  return OrderMessageRepository(ref.watch(supabaseProvider));
});

/// Review repository provider
final reviewRepositoryProvider = Provider<ReviewRepository>((ref) {
  return ReviewRepository(ref.watch(supabaseProvider));
});

/// Payout repository provider
final payoutRepositoryProvider = Provider<PayoutRepository>((ref) {
  return PayoutRepository(ref.watch(supabaseProvider));
});

/// Current user profile provider
final currentProfileProvider = FutureProvider<Profile?>((ref) async {
  final authRepo = ref.watch(authRepositoryProvider);
  return authRepo.getCurrentProfile();
});

/// Auth state notifier
class AuthNotifier extends StateNotifier<Profile?> {
  final AuthRepository _authRepo;
  final Ref _ref;

  AuthNotifier(this._authRepo, this._ref) : super(null) {
    _loadProfile();
  }

  Future<void> _loadProfile() async {
    state = await _authRepo.getCurrentProfile();
  }

  Future<void> refresh() async {
    await _loadProfile();
    _ref.invalidate(currentProfileProvider);
  }
}

final authNotifierProvider = StateNotifierProvider<AuthNotifier, Profile?>((
  ref,
) {
  return AuthNotifier(ref.watch(authRepositoryProvider), ref);
});
