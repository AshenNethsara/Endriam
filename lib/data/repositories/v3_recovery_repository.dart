import '../../domain/entities/v3_entities.dart';
import '../db/app_database.dart';

/// Typed repository for v3.0 recovery records: Personal Reasons, Morning Pledges,
/// Evening Reviews, and SOS Urge Logs.
class V3RecoveryRepository {
  final AppDatabase _db;

  const V3RecoveryRepository(this._db);

  Future<List<PersonalReason>> listReasons() => _db.getV3Reasons();

  Future<void> saveReason(PersonalReason reason) => _db.upsertV3Reason(reason);

  Future<void> deleteReason(String id) => _db.deleteV3Reason(id);

  Future<List<EveningReview>> listEveningReviews() => _db.getV3EveningReviews();

  Future<void> saveEveningReview(EveningReview review) => _db.upsertV3EveningReview(review);

  Future<void> deleteEveningReview(String dateKey) => _db.deleteV3EveningReview(dateKey);

  Future<List<UrgeLog>> listUrgeLogs() => _db.getV3UrgeLogs();

  Future<void> logUrge(UrgeLog log) => _db.insertV3UrgeLog(log);

  Future<bool> hasPledgedOn(String dateKey) => _db.hasPledgedOn(dateKey);

  Future<void> recordPledge(String dateKey, int timestampMs) =>
      _db.saveV3Pledge(dateKey, timestampMs);
}
