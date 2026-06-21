import 'package:equatable/equatable.dart';
import 'seller_program.dart';

class Profile extends Equatable {
  final String id;
  final String displayName;
  final String? bio;
  final String? avatarUrl;
  final bool isHost;
  final String? licenseNo;
  final String? licenseAuthority;
  final bool isVerified;
  final String? stripeAccountId;
  final String stripeOnboardingStatus;
  final bool stripeChargesEnabled;
  final bool stripePayoutsEnabled;
  final SellerProgram sellerProgram;
  final SettlementStrategy settlementStrategy;
  final int applicationFeeBps;
  final String? externalPaymentUrl;
  final DateTime createdAt;

  const Profile({
    required this.id,
    required this.displayName,
    this.bio,
    this.avatarUrl,
    required this.isHost,
    this.licenseNo,
    this.licenseAuthority,
    required this.isVerified,
    this.stripeAccountId,
    this.stripeOnboardingStatus = 'not_started',
    this.stripeChargesEnabled = false,
    this.stripePayoutsEnabled = false,
    this.sellerProgram = SellerProgram.directory,
    this.settlementStrategy = SettlementStrategy.externalSeller,
    this.applicationFeeBps = 0,
    this.externalPaymentUrl,
    required this.createdAt,
  });

  /// Returns true if this is a Layer A professional service
  bool get isLayerA => licenseNo != null && licenseNo!.isNotEmpty;

  factory Profile.fromJson(Map<String, dynamic> json) {
    return Profile(
      id: json['id'] as String,
      displayName: json['display_name'] as String,
      bio: json['bio'] as String?,
      avatarUrl: json['avatar_url'] as String?,
      isHost: json['is_host'] as bool? ?? true,
      licenseNo: json['license_no'] as String?,
      licenseAuthority: json['license_authority'] as String?,
      isVerified: json['is_verified'] as bool? ?? false,
      stripeAccountId: json['stripe_account_id'] as String?,
      stripeOnboardingStatus:
          json['stripe_onboarding_status'] as String? ?? 'not_started',
      stripeChargesEnabled: json['stripe_charges_enabled'] as bool? ?? false,
      stripePayoutsEnabled: json['stripe_payouts_enabled'] as bool? ?? false,
      sellerProgram: SellerProgramValue.parse(
        json['seller_program'] as String?,
      ),
      settlementStrategy: SettlementStrategyValue.parse(
        json['settlement_strategy'] as String?,
      ),
      applicationFeeBps: json['application_fee_bps'] as int? ?? 0,
      externalPaymentUrl: json['external_payment_url'] as String?,
      createdAt: DateTime.parse(json['created_at'] as String),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'display_name': displayName,
      'bio': bio,
      'avatar_url': avatarUrl,
      'is_host': isHost,
      'license_no': licenseNo,
      'license_authority': licenseAuthority,
      'is_verified': isVerified,
      'stripe_account_id': stripeAccountId,
      'stripe_onboarding_status': stripeOnboardingStatus,
      'stripe_charges_enabled': stripeChargesEnabled,
      'stripe_payouts_enabled': stripePayoutsEnabled,
      'seller_program': sellerProgram.dbValue,
      'settlement_strategy': settlementStrategy.dbValue,
      'application_fee_bps': applicationFeeBps,
      'external_payment_url': externalPaymentUrl,
      'created_at': createdAt.toIso8601String(),
    };
  }

  Profile copyWith({
    String? id,
    String? displayName,
    String? bio,
    String? avatarUrl,
    bool? isHost,
    String? licenseNo,
    String? licenseAuthority,
    bool? isVerified,
    String? stripeAccountId,
    String? stripeOnboardingStatus,
    bool? stripeChargesEnabled,
    bool? stripePayoutsEnabled,
    SellerProgram? sellerProgram,
    SettlementStrategy? settlementStrategy,
    int? applicationFeeBps,
    String? externalPaymentUrl,
    DateTime? createdAt,
  }) {
    return Profile(
      id: id ?? this.id,
      displayName: displayName ?? this.displayName,
      bio: bio ?? this.bio,
      avatarUrl: avatarUrl ?? this.avatarUrl,
      isHost: isHost ?? this.isHost,
      licenseNo: licenseNo ?? this.licenseNo,
      licenseAuthority: licenseAuthority ?? this.licenseAuthority,
      isVerified: isVerified ?? this.isVerified,
      stripeAccountId: stripeAccountId ?? this.stripeAccountId,
      stripeOnboardingStatus:
          stripeOnboardingStatus ?? this.stripeOnboardingStatus,
      stripeChargesEnabled: stripeChargesEnabled ?? this.stripeChargesEnabled,
      stripePayoutsEnabled: stripePayoutsEnabled ?? this.stripePayoutsEnabled,
      sellerProgram: sellerProgram ?? this.sellerProgram,
      settlementStrategy: settlementStrategy ?? this.settlementStrategy,
      applicationFeeBps: applicationFeeBps ?? this.applicationFeeBps,
      externalPaymentUrl: externalPaymentUrl ?? this.externalPaymentUrl,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  @override
  List<Object?> get props => [
    id,
    displayName,
    bio,
    avatarUrl,
    isHost,
    licenseNo,
    licenseAuthority,
    isVerified,
    stripeAccountId,
    stripeOnboardingStatus,
    stripeChargesEnabled,
    stripePayoutsEnabled,
    sellerProgram,
    settlementStrategy,
    applicationFeeBps,
    externalPaymentUrl,
    createdAt,
  ];
}
