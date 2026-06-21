enum SellerProgram { directory, inviteConnect, selfServeConnect }

enum SettlementStrategy { externalSeller, destinationCharge, platformTransfer }

extension SellerProgramValue on SellerProgram {
  String get dbValue => switch (this) {
    SellerProgram.directory => 'directory',
    SellerProgram.inviteConnect => 'invite_connect',
    SellerProgram.selfServeConnect => 'self_serve_connect',
  };

  String get label => switch (this) {
    SellerProgram.directory => 'Directory',
    SellerProgram.inviteConnect => 'Invite Connect',
    SellerProgram.selfServeConnect => 'Self-serve Connect',
  };

  static SellerProgram parse(String? value) => switch (value) {
    'invite_connect' => SellerProgram.inviteConnect,
    'self_serve_connect' => SellerProgram.selfServeConnect,
    _ => SellerProgram.directory,
  };
}

extension SettlementStrategyValue on SettlementStrategy {
  String get dbValue => switch (this) {
    SettlementStrategy.externalSeller => 'external_seller',
    SettlementStrategy.destinationCharge => 'destination_charge',
    SettlementStrategy.platformTransfer => 'platform_transfer',
  };

  String get label => switch (this) {
    SettlementStrategy.externalSeller => 'Seller 直接收款',
    SettlementStrategy.destinationCharge => 'Checkout 直接分賬',
    SettlementStrategy.platformTransfer => '完成後平台轉款',
  };

  static SettlementStrategy parse(String? value) => switch (value) {
    'destination_charge' => SettlementStrategy.destinationCharge,
    'platform_transfer' => SettlementStrategy.platformTransfer,
    _ => SettlementStrategy.externalSeller,
  };
}
