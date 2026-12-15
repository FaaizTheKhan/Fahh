/// Product enums mapped 1:1 to the check constraints in
/// `supabase/migrations/001_fahh_init.sql`.
enum AppMode {
  sender('SENDER', 'Sender'),
  captain('CAPTAIN', 'Captain');

  const AppMode(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static AppMode fromDb(Object? value) => AppMode.values.firstWhere(
    (mode) => mode.dbValue == value,
    orElse: () => AppMode.sender,
  );
}

enum KycStatus {
  unverified('UNVERIFIED', 'Not verified'),
  pending('PENDING', 'Under review'),
  approved('APPROVED', 'Verified Captain'),
  suspended('SUSPENDED', 'Suspended');

  const KycStatus(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static KycStatus fromDb(Object? value) => KycStatus.values.firstWhere(
    (status) => status.dbValue == value,
    orElse: () => KycStatus.unverified,
  );

  bool get isApproved => this == KycStatus.approved;
  bool get canEnterCaptainMode => this == KycStatus.approved;
}

enum DeliveryType {
  foodExpress(
    'FOOD_EXPRESS',
    'Food & Cravings Drop',
    'Food Drop',
    'FOOD_EXPRESS',
  ),
  localParcel(
    'LOCAL_PARCEL',
    'Local Express',
    'Local Parcel',
    'INTRA_CITY',
  ),
  intercityEnroute(
    'INTERCITY_ENROUTE',
    'Inter-City En-Route Saver',
    'En-Route Saver',
    'INTER_CITY',
  );

  const DeliveryType(
    this.dbValue,
    this.label,
    this.shortLabel,
    this.corridorType,
  );

  final String dbValue;
  final String label;
  final String shortLabel;

  /// Maps to `pricing_rules.corridor_type`.
  final String corridorType;

  static DeliveryType fromDb(Object? value) => DeliveryType.values.firstWhere(
    (type) => type.dbValue == value,
    orElse: () => DeliveryType.localParcel,
  );

  String get subtitle => switch (this) {
    DeliveryType.foodExpress => "Don't cook, just fahh! Hot cravings, handled.",
    DeliveryType.localParcel => 'Same-city door-to-door express delivery.',
    DeliveryType.intercityEnroute =>
      'Save more when a verified Captain is already heading your way.',
  };
}

enum PaymentMethod {
  escrow('ESCROW', 'FAHH Wallet (Escrow)'),
  cod('COD', 'Cash on Delivery');

  const PaymentMethod(this.dbValue, this.label);
  final String dbValue;
  final String label;

  static PaymentMethod fromDb(Object? value) =>
      PaymentMethod.values.firstWhere(
        (method) => method.dbValue == value,
        orElse: () => PaymentMethod.escrow,
      );
}

enum ParcelStatus {
  searching('SEARCHING', 'Searching', 0),
  matched('MATCHED', 'Captain assigned', 1),
  pickedUp('PICKED_UP', 'Picked up', 2),
  delivered('DELIVERED', 'Delivered', 3),
  cancelled('CANCELLED', 'Cancelled', -1),
  disputed('DISPUTED', 'Disputed', -1);

  const ParcelStatus(this.dbValue, this.label, this.step);
  final String dbValue;
  final String label;
  final int step;

  static ParcelStatus fromDb(Object? value) => ParcelStatus.values.firstWhere(
    (status) => status.dbValue == value,
    orElse: () => ParcelStatus.searching,
  );

  bool get isActive =>
      this == ParcelStatus.searching ||
      this == ParcelStatus.matched ||
      this == ParcelStatus.pickedUp;

  bool get isComplete => this == ParcelStatus.delivered;
}

enum VehicleType {
  bike('BIKE', 'Bike', 'Up to 8 kg • fastest in traffic'),
  car('CAR', 'Car', 'Up to 50 kg • weather protected'),
  van('VAN', 'Van', 'Up to 250 kg • bulky parcels'),
  commuterTransit(
    'COMMUTER_TRANSIT',
    'Bus / Train Commuter',
    'Earn on your daily commute',
  );

  const VehicleType(this.dbValue, this.label, this.subtitle);
  final String dbValue;
  final String label;
  final String subtitle;

  static VehicleType fromDb(Object? value) => VehicleType.values.firstWhere(
    (type) => type.dbValue == value,
    orElse: () => VehicleType.bike,
  );
}

enum RouteStatus {
  active('ACTIVE'),
  completed('COMPLETED'),
  cancelled('CANCELLED');

  const RouteStatus(this.dbValue);
  final String dbValue;

  static RouteStatus fromDb(Object? value) => RouteStatus.values.firstWhere(
    (status) => status.dbValue == value,
    orElse: () => RouteStatus.cancelled,
  );
}

enum WalletEntryType {
  topUp('TOPUP'),
  escrowHold('ESCROW_HOLD'),
  captainEarning('CAPTAIN_EARNING'),
  platformFee('PLATFORM_FEE'),
  codCollected('COD_COLLECTED'),
  codSettled('COD_SETTLED'),
  withdrawal('WITHDRAWAL'),
  senderSpend('SENDER_SPEND');

  const WalletEntryType(this.dbValue);
  final String dbValue;

  static WalletEntryType fromDb(Object? value) =>
      WalletEntryType.values.firstWhere(
        (type) => type.dbValue == value,
        orElse: () => WalletEntryType.senderSpend,
      );

  String get label => switch (this) {
    WalletEntryType.topUp => 'Wallet top-up',
    WalletEntryType.escrowHold => 'Escrow hold',
    WalletEntryType.captainEarning => 'Trip earning',
    WalletEntryType.platformFee => 'Platform fee',
    WalletEntryType.codCollected => 'COD collected',
    WalletEntryType.codSettled => 'COD settled',
    WalletEntryType.withdrawal => 'Withdrawal',
    WalletEntryType.senderSpend => 'Delivery spend',
  };

  bool get isCredit => switch (this) {
    WalletEntryType.topUp ||
    WalletEntryType.captainEarning ||
    WalletEntryType.codCollected => true,
    _ => false,
  };
}
