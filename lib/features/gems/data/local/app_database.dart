import 'package:drift/drift.dart';
import 'package:drift/native.dart';

part 'app_database.g.dart';

/// One row per captured gem. Everything needed for an offline capture lives
/// here; no network call is needed to create or save a draft.
@DataClassName('GemSubmission')
class GemSubmissions extends Table {
  TextColumn get localUuid => text()();
  TextColumn get ownerUid => text()();
  TextColumn get status => text().withDefault(const Constant('draft'))();
  TextColumn get serverStatus => text().nullable()();
  TextColumn get serverId => text().nullable()();
  TextColumn get serverNote => text().nullable()();
  TextColumn get name => text().nullable()();
  TextColumn get category => text().nullable()();
  TextColumn get note => text().nullable()();
  RealColumn get lat => real()();
  RealColumn get lng => real()();
  RealColumn get accuracyM => real()();
  DateTimeColumn get capturedAt => dateTime()();
  BoolColumn get isMocked => boolean().withDefault(const Constant(false))();
  RealColumn get adjLat => real().nullable()();
  RealColumn get adjLng => real().nullable()();
  TextColumn get source => text().withDefault(const Constant('camera'))();
  BoolColumn get isSacred => boolean().withDefault(const Constant(false))();
  IntColumn get attempts => integer().withDefault(const Constant(0))();
  DateTimeColumn get nextRetryAt => dateTime().nullable()();
  TextColumn get lastError => text().nullable()();
  DateTimeColumn get createdAt => dateTime().withDefault(currentDateAndTime)();
  DateTimeColumn get updatedAt => dateTime().withDefault(currentDateAndTime)();

  @override
  Set<Column> get primaryKey => {localUuid};
}

/// Up to three photos per gem. [uploadedKey] is recorded after a successful
/// signed PUT so a retry skips photos that already reached storage.
@DataClassName('GemPhotoLocal')
class GemPhotosLocal extends Table {
  TextColumn get id => text()();
  TextColumn get localUuid => text().references(
    GemSubmissions,
    #localUuid,
    onDelete: KeyAction.cascade,
  )();
  IntColumn get position => integer()();
  TextColumn get relPath => text()();
  IntColumn get bytes => integer().withDefault(const Constant(0))();
  TextColumn get uploadedKey => text().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}

@DriftDatabase(tables: [GemSubmissions, GemPhotosLocal])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  /// Used by widget tests. Production code must use the shared file opener in
  /// database_provider.dart so the app and the background isolate see the
  /// same rows.
  AppDatabase.forTesting() : super(NativeDatabase.memory());

  @override
  int get schemaVersion => 1;
}
