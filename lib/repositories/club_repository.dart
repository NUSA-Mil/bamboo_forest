import 'dart:math';
import 'package:dio/dio.dart';
import '../models/club_member.dart';
import 'pb_repository.dart';

class ClubRepository {
  final PbRepository<ClubMember> members;

  ClubRepository({required Dio dio})
    : members = PbRepository<ClubMember>(
        dio: dio,
        collection: 'club_members',
        fromJson: ClubMember.fromJson,
        defaultExpand: 'user,favoriteRegion',
      );

  /// Получить клубную карту конкретного пользователя (связь 1:1)
  Future<ClubMember?> getByUserId(String userId) async {
    if (userId.isEmpty) return null;
    final list = await members.getAll(filter: 'user = "$userId"');
    if (list.isEmpty) return null;
    return list.first;
  }

  /// Получить или автоматически создать базовую карту клиента, если её ещё не было
  Future<ClubMember> getOrCreateForUser(String userId) async {
    final existing = await getByUserId(userId);
    if (existing != null) return existing;

    final randomNum = 1000 + Random().nextInt(8999);
    final now = DateTime.now().toUtc();
    return members.create({
      'user': userId,
      'cardNumber': 'BF-$randomNum',
      'tier': 'bamboo',
      'issuedAt': now.toIso8601String(),
      'expiresAt': now.add(const Duration(days: 365)).toIso8601String(),
      'isBlocked': false,
      'savedAddress': '',
    });
  }

  /// Сохранение адреса доставки в профиль клиента при оформлении заказа
  Future<ClubMember> saveAddressForUser({
    required String userId,
    required String address,
  }) async {
    final profile = await getOrCreateForUser(userId);
    return members.update(profile.id, {'savedAddress': address.trim()});
  }
}
