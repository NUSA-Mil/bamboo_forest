enum ClubTier {
  bamboo('bamboo', 'Бамбуковый (Базовый)', 5),
  gold('gold', 'Золотой дракон', 10),
  jade('jade', 'Нефритовый (VIP)', 15);

  final String code;
  final String label;
  final int discountPercent;

  const ClubTier(this.code, this.label, this.discountPercent);

  static ClubTier fromCode(String? code) {
    for (final tier in ClubTier.values) {
      if (tier.code == code) return tier;
    }
    return ClubTier.bamboo;
  }
}

class ClubCard {
  final String cardNumber; // формат BF-XXXX
  final ClubTier tier;
  final DateTime issuedAt;
  final DateTime expiresAt;
  final bool isBlocked;

  const ClubCard({
    required this.cardNumber,
    required this.tier,
    required this.issuedAt,
    required this.expiresAt,
    this.isBlocked = false,
  });

  bool get isExpired => expiresAt.isBefore(DateTime.now());
  bool get isUsable => !isBlocked && !isExpired;
  int get effectiveDiscountPercent => isUsable ? tier.discountPercent : 0;

  ClubCard copyWith({
    String? cardNumber,
    ClubTier? tier,
    DateTime? issuedAt,
    DateTime? expiresAt,
    bool? isBlocked,
  }) {
    return ClubCard(
      cardNumber: cardNumber ?? this.cardNumber,
      tier: tier ?? this.tier,
      issuedAt: issuedAt ?? this.issuedAt,
      expiresAt: expiresAt ?? this.expiresAt,
      isBlocked: isBlocked ?? this.isBlocked,
    );
  }
}

/// Профиль клиента (связь 1:1 с users + клубная карта + сохранённый адрес доставки)
class ClubMember {
  final String id;
  final String userId;
  final String? userName;
  final String? userEmail;
  final String? favoriteRegionId;
  final String? favoriteRegionName;
  final String savedAddress;
  final ClubCard card;
  final DateTime? deletedAt;

  const ClubMember({
    required this.id,
    required this.userId,
    this.userName,
    this.userEmail,
    this.favoriteRegionId,
    this.favoriteRegionName,
    this.savedAddress = '',
    required this.card,
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  ClubMember copyWith({
    String? id,
    String? userId,
    String? userName,
    String? userEmail,
    String? favoriteRegionId,
    String? favoriteRegionName,
    bool clearFavoriteRegion = false,
    String? savedAddress,
    ClubCard? card,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return ClubMember(
      id: id ?? this.id,
      userId: userId ?? this.userId,
      userName: userName ?? this.userName,
      userEmail: userEmail ?? this.userEmail,
      favoriteRegionId: clearFavoriteRegion
          ? null
          : (favoriteRegionId ?? this.favoriteRegionId),
      favoriteRegionName: clearFavoriteRegion
          ? null
          : (favoriteRegionName ?? this.favoriteRegionName),
      savedAddress: savedAddress ?? this.savedAddress,
      card: card ?? this.card,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'user': userId,
    'favoriteRegion': favoriteRegionId,
    'savedAddress': savedAddress,
    'cardNumber': card.cardNumber,
    'tier': card.tier.code,
    'issuedAt': card.issuedAt.toUtc().toIso8601String(),
    'expiresAt': card.expiresAt.toUtc().toIso8601String(),
    'isBlocked': card.isBlocked,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory ClubMember.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    String? expandedUserName;
    String? expandedUserEmail;
    String? expandedRegionName;

    if (expand is Map<String, dynamic>) {
      final userObj = expand['user'];
      if (userObj is Map<String, dynamic>) {
        expandedUserName = userObj['name'] as String?;
        expandedUserEmail = userObj['email'] as String?;
      }
      final regObj = expand['favoriteRegion'];
      if (regObj is Map<String, dynamic>) {
        expandedRegionName = regObj['name'] as String?;
      }
    }

    final rawFavReg = json['favoriteRegion'] as String?;
    final rawDeleted = json['deletedAt'] as String?;

    return ClubMember(
      id: json['id'] as String? ?? '',
      userId: json['user'] as String? ?? '',
      userName: expandedUserName,
      userEmail: expandedUserEmail,
      favoriteRegionId: (rawFavReg == null || rawFavReg.isEmpty)
          ? null
          : rawFavReg,
      favoriteRegionName: expandedRegionName,
      savedAddress: json['savedAddress'] as String? ?? '',
      card: ClubCard(
        cardNumber: json['cardNumber'] as String? ?? 'BF-0000',
        tier: ClubTier.fromCode(json['tier'] as String?),
        issuedAt:
            DateTime.tryParse(json['issuedAt'] as String? ?? '') ??
            DateTime(2025, 1, 1),
        expiresAt:
            DateTime.tryParse(json['expiresAt'] as String? ?? '') ??
            DateTime(2027, 1, 1),
        isBlocked: json['isBlocked'] as bool? ?? false,
      ),
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }
}
