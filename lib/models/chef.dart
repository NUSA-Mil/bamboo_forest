class Chef {
  final String id;
  final String fullName;
  final String specialtyRegionId;
  final String? specialtyRegionName;
  final String rank;
  final int experienceYears;
  final String bio;
  final DateTime? deletedAt;

  const Chef({
    required this.id,
    required this.fullName,
    required this.specialtyRegionId,
    this.specialtyRegionName,
    required this.rank,
    required this.experienceYears,
    this.bio = '',
    this.deletedAt,
  });

  bool get isDeleted => deletedAt != null;

  Chef copyWith({
    String? id,
    String? fullName,
    String? specialtyRegionId,
    String? specialtyRegionName,
    String? rank,
    int? experienceYears,
    String? bio,
    DateTime? deletedAt,
    bool clearDeletedAt = false,
  }) {
    return Chef(
      id: id ?? this.id,
      fullName: fullName ?? this.fullName,
      specialtyRegionId: specialtyRegionId ?? this.specialtyRegionId,
      specialtyRegionName: specialtyRegionName ?? this.specialtyRegionName,
      rank: rank ?? this.rank,
      experienceYears: experienceYears ?? this.experienceYears,
      bio: bio ?? this.bio,
      deletedAt: clearDeletedAt ? null : (deletedAt ?? this.deletedAt),
    );
  }

  Map<String, dynamic> toJson() => {
    'fullName': fullName,
    'specialtyRegion': specialtyRegionId,
    'rank': rank,
    'experienceYears': experienceYears,
    'bio': bio,
    'deletedAt': deletedAt?.toUtc().toIso8601String(),
  };

  factory Chef.fromJson(Map<String, dynamic> json) {
    final expand = json['expand'];
    String? expandedRegionName;
    if (expand is Map<String, dynamic>) {
      final reg = expand['specialtyRegion'];
      if (reg is Map<String, dynamic>) {
        expandedRegionName = reg['name'] as String?;
      }
    }

    final rawDeleted = json['deletedAt'] as String?;
    return Chef(
      id: json['id'] as String? ?? '',
      fullName: json['fullName'] as String? ?? '',
      specialtyRegionId: json['specialtyRegion'] as String? ?? '',
      specialtyRegionName: expandedRegionName,
      rank: json['rank'] as String? ?? '',
      experienceYears: (json['experienceYears'] as num?)?.toInt() ?? 0,
      bio: json['bio'] as String? ?? '',
      deletedAt: (rawDeleted == null || rawDeleted.isEmpty)
          ? null
          : DateTime.tryParse(rawDeleted),
    );
  }

  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      other is Chef && runtimeType == other.runtimeType && id == other.id;

  @override
  int get hashCode => id.hashCode;
}
