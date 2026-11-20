// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'app_database.dart';

// ignore_for_file: type=lint
class $GemSubmissionsTable extends GemSubmissions
    with TableInfo<$GemSubmissionsTable, GemSubmission> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GemSubmissionsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _localUuidMeta = const VerificationMeta(
    'localUuid',
  );
  @override
  late final GeneratedColumn<String> localUuid = GeneratedColumn<String>(
    'local_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _ownerUidMeta = const VerificationMeta(
    'ownerUid',
  );
  @override
  late final GeneratedColumn<String> ownerUid = GeneratedColumn<String>(
    'owner_uid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
    'status',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('draft'),
  );
  static const VerificationMeta _serverStatusMeta = const VerificationMeta(
    'serverStatus',
  );
  @override
  late final GeneratedColumn<String> serverStatus = GeneratedColumn<String>(
    'server_status',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverIdMeta = const VerificationMeta(
    'serverId',
  );
  @override
  late final GeneratedColumn<String> serverId = GeneratedColumn<String>(
    'server_id',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _serverNoteMeta = const VerificationMeta(
    'serverNote',
  );
  @override
  late final GeneratedColumn<String> serverNote = GeneratedColumn<String>(
    'server_note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
    'name',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _categoryMeta = const VerificationMeta(
    'category',
  );
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
    'category',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
    'note',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _latMeta = const VerificationMeta('lat');
  @override
  late final GeneratedColumn<double> lat = GeneratedColumn<double>(
    'lat',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _lngMeta = const VerificationMeta('lng');
  @override
  late final GeneratedColumn<double> lng = GeneratedColumn<double>(
    'lng',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _accuracyMMeta = const VerificationMeta(
    'accuracyM',
  );
  @override
  late final GeneratedColumn<double> accuracyM = GeneratedColumn<double>(
    'accuracy_m',
    aliasedName,
    false,
    type: DriftSqlType.double,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _capturedAtMeta = const VerificationMeta(
    'capturedAt',
  );
  @override
  late final GeneratedColumn<DateTime> capturedAt = GeneratedColumn<DateTime>(
    'captured_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _isMockedMeta = const VerificationMeta(
    'isMocked',
  );
  @override
  late final GeneratedColumn<bool> isMocked = GeneratedColumn<bool>(
    'is_mocked',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_mocked" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _adjLatMeta = const VerificationMeta('adjLat');
  @override
  late final GeneratedColumn<double> adjLat = GeneratedColumn<double>(
    'adj_lat',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _adjLngMeta = const VerificationMeta('adjLng');
  @override
  late final GeneratedColumn<double> adjLng = GeneratedColumn<double>(
    'adj_lng',
    aliasedName,
    true,
    type: DriftSqlType.double,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
    'source',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
    defaultValue: const Constant('camera'),
  );
  static const VerificationMeta _isSacredMeta = const VerificationMeta(
    'isSacred',
  );
  @override
  late final GeneratedColumn<bool> isSacred = GeneratedColumn<bool>(
    'is_sacred',
    aliasedName,
    false,
    type: DriftSqlType.bool,
    requiredDuringInsert: false,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'CHECK ("is_sacred" IN (0, 1))',
    ),
    defaultValue: const Constant(false),
  );
  static const VerificationMeta _attemptsMeta = const VerificationMeta(
    'attempts',
  );
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
    'attempts',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _nextRetryAtMeta = const VerificationMeta(
    'nextRetryAt',
  );
  @override
  late final GeneratedColumn<DateTime> nextRetryAt = GeneratedColumn<DateTime>(
    'next_retry_at',
    aliasedName,
    true,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _lastErrorMeta = const VerificationMeta(
    'lastError',
  );
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
    'last_error',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  static const VerificationMeta _createdAtMeta = const VerificationMeta(
    'createdAt',
  );
  @override
  late final GeneratedColumn<DateTime> createdAt = GeneratedColumn<DateTime>(
    'created_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  static const VerificationMeta _updatedAtMeta = const VerificationMeta(
    'updatedAt',
  );
  @override
  late final GeneratedColumn<DateTime> updatedAt = GeneratedColumn<DateTime>(
    'updated_at',
    aliasedName,
    false,
    type: DriftSqlType.dateTime,
    requiredDuringInsert: false,
    defaultValue: currentDateAndTime,
  );
  @override
  List<GeneratedColumn> get $columns => [
    localUuid,
    ownerUid,
    status,
    serverStatus,
    serverId,
    serverNote,
    name,
    category,
    note,
    lat,
    lng,
    accuracyM,
    capturedAt,
    isMocked,
    adjLat,
    adjLng,
    source,
    isSacred,
    attempts,
    nextRetryAt,
    lastError,
    createdAt,
    updatedAt,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gem_submissions';
  @override
  VerificationContext validateIntegrity(
    Insertable<GemSubmission> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('local_uuid')) {
      context.handle(
        _localUuidMeta,
        localUuid.isAcceptableOrUnknown(data['local_uuid']!, _localUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_localUuidMeta);
    }
    if (data.containsKey('owner_uid')) {
      context.handle(
        _ownerUidMeta,
        ownerUid.isAcceptableOrUnknown(data['owner_uid']!, _ownerUidMeta),
      );
    } else if (isInserting) {
      context.missing(_ownerUidMeta);
    }
    if (data.containsKey('status')) {
      context.handle(
        _statusMeta,
        status.isAcceptableOrUnknown(data['status']!, _statusMeta),
      );
    }
    if (data.containsKey('server_status')) {
      context.handle(
        _serverStatusMeta,
        serverStatus.isAcceptableOrUnknown(
          data['server_status']!,
          _serverStatusMeta,
        ),
      );
    }
    if (data.containsKey('server_id')) {
      context.handle(
        _serverIdMeta,
        serverId.isAcceptableOrUnknown(data['server_id']!, _serverIdMeta),
      );
    }
    if (data.containsKey('server_note')) {
      context.handle(
        _serverNoteMeta,
        serverNote.isAcceptableOrUnknown(data['server_note']!, _serverNoteMeta),
      );
    }
    if (data.containsKey('name')) {
      context.handle(
        _nameMeta,
        name.isAcceptableOrUnknown(data['name']!, _nameMeta),
      );
    }
    if (data.containsKey('category')) {
      context.handle(
        _categoryMeta,
        category.isAcceptableOrUnknown(data['category']!, _categoryMeta),
      );
    }
    if (data.containsKey('note')) {
      context.handle(
        _noteMeta,
        note.isAcceptableOrUnknown(data['note']!, _noteMeta),
      );
    }
    if (data.containsKey('lat')) {
      context.handle(
        _latMeta,
        lat.isAcceptableOrUnknown(data['lat']!, _latMeta),
      );
    } else if (isInserting) {
      context.missing(_latMeta);
    }
    if (data.containsKey('lng')) {
      context.handle(
        _lngMeta,
        lng.isAcceptableOrUnknown(data['lng']!, _lngMeta),
      );
    } else if (isInserting) {
      context.missing(_lngMeta);
    }
    if (data.containsKey('accuracy_m')) {
      context.handle(
        _accuracyMMeta,
        accuracyM.isAcceptableOrUnknown(data['accuracy_m']!, _accuracyMMeta),
      );
    } else if (isInserting) {
      context.missing(_accuracyMMeta);
    }
    if (data.containsKey('captured_at')) {
      context.handle(
        _capturedAtMeta,
        capturedAt.isAcceptableOrUnknown(data['captured_at']!, _capturedAtMeta),
      );
    } else if (isInserting) {
      context.missing(_capturedAtMeta);
    }
    if (data.containsKey('is_mocked')) {
      context.handle(
        _isMockedMeta,
        isMocked.isAcceptableOrUnknown(data['is_mocked']!, _isMockedMeta),
      );
    }
    if (data.containsKey('adj_lat')) {
      context.handle(
        _adjLatMeta,
        adjLat.isAcceptableOrUnknown(data['adj_lat']!, _adjLatMeta),
      );
    }
    if (data.containsKey('adj_lng')) {
      context.handle(
        _adjLngMeta,
        adjLng.isAcceptableOrUnknown(data['adj_lng']!, _adjLngMeta),
      );
    }
    if (data.containsKey('source')) {
      context.handle(
        _sourceMeta,
        source.isAcceptableOrUnknown(data['source']!, _sourceMeta),
      );
    }
    if (data.containsKey('is_sacred')) {
      context.handle(
        _isSacredMeta,
        isSacred.isAcceptableOrUnknown(data['is_sacred']!, _isSacredMeta),
      );
    }
    if (data.containsKey('attempts')) {
      context.handle(
        _attemptsMeta,
        attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta),
      );
    }
    if (data.containsKey('next_retry_at')) {
      context.handle(
        _nextRetryAtMeta,
        nextRetryAt.isAcceptableOrUnknown(
          data['next_retry_at']!,
          _nextRetryAtMeta,
        ),
      );
    }
    if (data.containsKey('last_error')) {
      context.handle(
        _lastErrorMeta,
        lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta),
      );
    }
    if (data.containsKey('created_at')) {
      context.handle(
        _createdAtMeta,
        createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta),
      );
    }
    if (data.containsKey('updated_at')) {
      context.handle(
        _updatedAtMeta,
        updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {localUuid};
  @override
  GemSubmission map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GemSubmission(
      localUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_uuid'],
      )!,
      ownerUid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}owner_uid'],
      )!,
      status: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}status'],
      )!,
      serverStatus: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_status'],
      ),
      serverId: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_id'],
      ),
      serverNote: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}server_note'],
      ),
      name: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}name'],
      ),
      category: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}category'],
      ),
      note: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}note'],
      ),
      lat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lat'],
      )!,
      lng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}lng'],
      )!,
      accuracyM: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}accuracy_m'],
      )!,
      capturedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}captured_at'],
      )!,
      isMocked: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_mocked'],
      )!,
      adjLat: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}adj_lat'],
      ),
      adjLng: attachedDatabase.typeMapping.read(
        DriftSqlType.double,
        data['${effectivePrefix}adj_lng'],
      ),
      source: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}source'],
      )!,
      isSacred: attachedDatabase.typeMapping.read(
        DriftSqlType.bool,
        data['${effectivePrefix}is_sacred'],
      )!,
      attempts: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}attempts'],
      )!,
      nextRetryAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}next_retry_at'],
      ),
      lastError: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}last_error'],
      ),
      createdAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}created_at'],
      )!,
      updatedAt: attachedDatabase.typeMapping.read(
        DriftSqlType.dateTime,
        data['${effectivePrefix}updated_at'],
      )!,
    );
  }

  @override
  $GemSubmissionsTable createAlias(String alias) {
    return $GemSubmissionsTable(attachedDatabase, alias);
  }
}

class GemSubmission extends DataClass implements Insertable<GemSubmission> {
  final String localUuid;
  final String ownerUid;
  final String status;
  final String? serverStatus;
  final String? serverId;
  final String? serverNote;
  final String? name;
  final String? category;
  final String? note;
  final double lat;
  final double lng;
  final double accuracyM;
  final DateTime capturedAt;
  final bool isMocked;
  final double? adjLat;
  final double? adjLng;
  final String source;
  final bool isSacred;
  final int attempts;
  final DateTime? nextRetryAt;
  final String? lastError;
  final DateTime createdAt;
  final DateTime updatedAt;
  const GemSubmission({
    required this.localUuid,
    required this.ownerUid,
    required this.status,
    this.serverStatus,
    this.serverId,
    this.serverNote,
    this.name,
    this.category,
    this.note,
    required this.lat,
    required this.lng,
    required this.accuracyM,
    required this.capturedAt,
    required this.isMocked,
    this.adjLat,
    this.adjLng,
    required this.source,
    required this.isSacred,
    required this.attempts,
    this.nextRetryAt,
    this.lastError,
    required this.createdAt,
    required this.updatedAt,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['local_uuid'] = Variable<String>(localUuid);
    map['owner_uid'] = Variable<String>(ownerUid);
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || serverStatus != null) {
      map['server_status'] = Variable<String>(serverStatus);
    }
    if (!nullToAbsent || serverId != null) {
      map['server_id'] = Variable<String>(serverId);
    }
    if (!nullToAbsent || serverNote != null) {
      map['server_note'] = Variable<String>(serverNote);
    }
    if (!nullToAbsent || name != null) {
      map['name'] = Variable<String>(name);
    }
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['lat'] = Variable<double>(lat);
    map['lng'] = Variable<double>(lng);
    map['accuracy_m'] = Variable<double>(accuracyM);
    map['captured_at'] = Variable<DateTime>(capturedAt);
    map['is_mocked'] = Variable<bool>(isMocked);
    if (!nullToAbsent || adjLat != null) {
      map['adj_lat'] = Variable<double>(adjLat);
    }
    if (!nullToAbsent || adjLng != null) {
      map['adj_lng'] = Variable<double>(adjLng);
    }
    map['source'] = Variable<String>(source);
    map['is_sacred'] = Variable<bool>(isSacred);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || nextRetryAt != null) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt);
    }
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['created_at'] = Variable<DateTime>(createdAt);
    map['updated_at'] = Variable<DateTime>(updatedAt);
    return map;
  }

  GemSubmissionsCompanion toCompanion(bool nullToAbsent) {
    return GemSubmissionsCompanion(
      localUuid: Value(localUuid),
      ownerUid: Value(ownerUid),
      status: Value(status),
      serverStatus: serverStatus == null && nullToAbsent
          ? const Value.absent()
          : Value(serverStatus),
      serverId: serverId == null && nullToAbsent
          ? const Value.absent()
          : Value(serverId),
      serverNote: serverNote == null && nullToAbsent
          ? const Value.absent()
          : Value(serverNote),
      name: name == null && nullToAbsent ? const Value.absent() : Value(name),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      lat: Value(lat),
      lng: Value(lng),
      accuracyM: Value(accuracyM),
      capturedAt: Value(capturedAt),
      isMocked: Value(isMocked),
      adjLat: adjLat == null && nullToAbsent
          ? const Value.absent()
          : Value(adjLat),
      adjLng: adjLng == null && nullToAbsent
          ? const Value.absent()
          : Value(adjLng),
      source: Value(source),
      isSacred: Value(isSacred),
      attempts: Value(attempts),
      nextRetryAt: nextRetryAt == null && nullToAbsent
          ? const Value.absent()
          : Value(nextRetryAt),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      createdAt: Value(createdAt),
      updatedAt: Value(updatedAt),
    );
  }

  factory GemSubmission.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GemSubmission(
      localUuid: serializer.fromJson<String>(json['localUuid']),
      ownerUid: serializer.fromJson<String>(json['ownerUid']),
      status: serializer.fromJson<String>(json['status']),
      serverStatus: serializer.fromJson<String?>(json['serverStatus']),
      serverId: serializer.fromJson<String?>(json['serverId']),
      serverNote: serializer.fromJson<String?>(json['serverNote']),
      name: serializer.fromJson<String?>(json['name']),
      category: serializer.fromJson<String?>(json['category']),
      note: serializer.fromJson<String?>(json['note']),
      lat: serializer.fromJson<double>(json['lat']),
      lng: serializer.fromJson<double>(json['lng']),
      accuracyM: serializer.fromJson<double>(json['accuracyM']),
      capturedAt: serializer.fromJson<DateTime>(json['capturedAt']),
      isMocked: serializer.fromJson<bool>(json['isMocked']),
      adjLat: serializer.fromJson<double?>(json['adjLat']),
      adjLng: serializer.fromJson<double?>(json['adjLng']),
      source: serializer.fromJson<String>(json['source']),
      isSacred: serializer.fromJson<bool>(json['isSacred']),
      attempts: serializer.fromJson<int>(json['attempts']),
      nextRetryAt: serializer.fromJson<DateTime?>(json['nextRetryAt']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      createdAt: serializer.fromJson<DateTime>(json['createdAt']),
      updatedAt: serializer.fromJson<DateTime>(json['updatedAt']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'localUuid': serializer.toJson<String>(localUuid),
      'ownerUid': serializer.toJson<String>(ownerUid),
      'status': serializer.toJson<String>(status),
      'serverStatus': serializer.toJson<String?>(serverStatus),
      'serverId': serializer.toJson<String?>(serverId),
      'serverNote': serializer.toJson<String?>(serverNote),
      'name': serializer.toJson<String?>(name),
      'category': serializer.toJson<String?>(category),
      'note': serializer.toJson<String?>(note),
      'lat': serializer.toJson<double>(lat),
      'lng': serializer.toJson<double>(lng),
      'accuracyM': serializer.toJson<double>(accuracyM),
      'capturedAt': serializer.toJson<DateTime>(capturedAt),
      'isMocked': serializer.toJson<bool>(isMocked),
      'adjLat': serializer.toJson<double?>(adjLat),
      'adjLng': serializer.toJson<double?>(adjLng),
      'source': serializer.toJson<String>(source),
      'isSacred': serializer.toJson<bool>(isSacred),
      'attempts': serializer.toJson<int>(attempts),
      'nextRetryAt': serializer.toJson<DateTime?>(nextRetryAt),
      'lastError': serializer.toJson<String?>(lastError),
      'createdAt': serializer.toJson<DateTime>(createdAt),
      'updatedAt': serializer.toJson<DateTime>(updatedAt),
    };
  }

  GemSubmission copyWith({
    String? localUuid,
    String? ownerUid,
    String? status,
    Value<String?> serverStatus = const Value.absent(),
    Value<String?> serverId = const Value.absent(),
    Value<String?> serverNote = const Value.absent(),
    Value<String?> name = const Value.absent(),
    Value<String?> category = const Value.absent(),
    Value<String?> note = const Value.absent(),
    double? lat,
    double? lng,
    double? accuracyM,
    DateTime? capturedAt,
    bool? isMocked,
    Value<double?> adjLat = const Value.absent(),
    Value<double?> adjLng = const Value.absent(),
    String? source,
    bool? isSacred,
    int? attempts,
    Value<DateTime?> nextRetryAt = const Value.absent(),
    Value<String?> lastError = const Value.absent(),
    DateTime? createdAt,
    DateTime? updatedAt,
  }) => GemSubmission(
    localUuid: localUuid ?? this.localUuid,
    ownerUid: ownerUid ?? this.ownerUid,
    status: status ?? this.status,
    serverStatus: serverStatus.present ? serverStatus.value : this.serverStatus,
    serverId: serverId.present ? serverId.value : this.serverId,
    serverNote: serverNote.present ? serverNote.value : this.serverNote,
    name: name.present ? name.value : this.name,
    category: category.present ? category.value : this.category,
    note: note.present ? note.value : this.note,
    lat: lat ?? this.lat,
    lng: lng ?? this.lng,
    accuracyM: accuracyM ?? this.accuracyM,
    capturedAt: capturedAt ?? this.capturedAt,
    isMocked: isMocked ?? this.isMocked,
    adjLat: adjLat.present ? adjLat.value : this.adjLat,
    adjLng: adjLng.present ? adjLng.value : this.adjLng,
    source: source ?? this.source,
    isSacred: isSacred ?? this.isSacred,
    attempts: attempts ?? this.attempts,
    nextRetryAt: nextRetryAt.present ? nextRetryAt.value : this.nextRetryAt,
    lastError: lastError.present ? lastError.value : this.lastError,
    createdAt: createdAt ?? this.createdAt,
    updatedAt: updatedAt ?? this.updatedAt,
  );
  GemSubmission copyWithCompanion(GemSubmissionsCompanion data) {
    return GemSubmission(
      localUuid: data.localUuid.present ? data.localUuid.value : this.localUuid,
      ownerUid: data.ownerUid.present ? data.ownerUid.value : this.ownerUid,
      status: data.status.present ? data.status.value : this.status,
      serverStatus: data.serverStatus.present
          ? data.serverStatus.value
          : this.serverStatus,
      serverId: data.serverId.present ? data.serverId.value : this.serverId,
      serverNote: data.serverNote.present
          ? data.serverNote.value
          : this.serverNote,
      name: data.name.present ? data.name.value : this.name,
      category: data.category.present ? data.category.value : this.category,
      note: data.note.present ? data.note.value : this.note,
      lat: data.lat.present ? data.lat.value : this.lat,
      lng: data.lng.present ? data.lng.value : this.lng,
      accuracyM: data.accuracyM.present ? data.accuracyM.value : this.accuracyM,
      capturedAt: data.capturedAt.present
          ? data.capturedAt.value
          : this.capturedAt,
      isMocked: data.isMocked.present ? data.isMocked.value : this.isMocked,
      adjLat: data.adjLat.present ? data.adjLat.value : this.adjLat,
      adjLng: data.adjLng.present ? data.adjLng.value : this.adjLng,
      source: data.source.present ? data.source.value : this.source,
      isSacred: data.isSacred.present ? data.isSacred.value : this.isSacred,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      nextRetryAt: data.nextRetryAt.present
          ? data.nextRetryAt.value
          : this.nextRetryAt,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GemSubmission(')
          ..write('localUuid: $localUuid, ')
          ..write('ownerUid: $ownerUid, ')
          ..write('status: $status, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('serverId: $serverId, ')
          ..write('serverNote: $serverNote, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('note: $note, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('isMocked: $isMocked, ')
          ..write('adjLat: $adjLat, ')
          ..write('adjLng: $adjLng, ')
          ..write('source: $source, ')
          ..write('isSacred: $isSacred, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
    localUuid,
    ownerUid,
    status,
    serverStatus,
    serverId,
    serverNote,
    name,
    category,
    note,
    lat,
    lng,
    accuracyM,
    capturedAt,
    isMocked,
    adjLat,
    adjLng,
    source,
    isSacred,
    attempts,
    nextRetryAt,
    lastError,
    createdAt,
    updatedAt,
  ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GemSubmission &&
          other.localUuid == this.localUuid &&
          other.ownerUid == this.ownerUid &&
          other.status == this.status &&
          other.serverStatus == this.serverStatus &&
          other.serverId == this.serverId &&
          other.serverNote == this.serverNote &&
          other.name == this.name &&
          other.category == this.category &&
          other.note == this.note &&
          other.lat == this.lat &&
          other.lng == this.lng &&
          other.accuracyM == this.accuracyM &&
          other.capturedAt == this.capturedAt &&
          other.isMocked == this.isMocked &&
          other.adjLat == this.adjLat &&
          other.adjLng == this.adjLng &&
          other.source == this.source &&
          other.isSacred == this.isSacred &&
          other.attempts == this.attempts &&
          other.nextRetryAt == this.nextRetryAt &&
          other.lastError == this.lastError &&
          other.createdAt == this.createdAt &&
          other.updatedAt == this.updatedAt);
}

class GemSubmissionsCompanion extends UpdateCompanion<GemSubmission> {
  final Value<String> localUuid;
  final Value<String> ownerUid;
  final Value<String> status;
  final Value<String?> serverStatus;
  final Value<String?> serverId;
  final Value<String?> serverNote;
  final Value<String?> name;
  final Value<String?> category;
  final Value<String?> note;
  final Value<double> lat;
  final Value<double> lng;
  final Value<double> accuracyM;
  final Value<DateTime> capturedAt;
  final Value<bool> isMocked;
  final Value<double?> adjLat;
  final Value<double?> adjLng;
  final Value<String> source;
  final Value<bool> isSacred;
  final Value<int> attempts;
  final Value<DateTime?> nextRetryAt;
  final Value<String?> lastError;
  final Value<DateTime> createdAt;
  final Value<DateTime> updatedAt;
  final Value<int> rowid;
  const GemSubmissionsCompanion({
    this.localUuid = const Value.absent(),
    this.ownerUid = const Value.absent(),
    this.status = const Value.absent(),
    this.serverStatus = const Value.absent(),
    this.serverId = const Value.absent(),
    this.serverNote = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.note = const Value.absent(),
    this.lat = const Value.absent(),
    this.lng = const Value.absent(),
    this.accuracyM = const Value.absent(),
    this.capturedAt = const Value.absent(),
    this.isMocked = const Value.absent(),
    this.adjLat = const Value.absent(),
    this.adjLng = const Value.absent(),
    this.source = const Value.absent(),
    this.isSacred = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GemSubmissionsCompanion.insert({
    required String localUuid,
    required String ownerUid,
    this.status = const Value.absent(),
    this.serverStatus = const Value.absent(),
    this.serverId = const Value.absent(),
    this.serverNote = const Value.absent(),
    this.name = const Value.absent(),
    this.category = const Value.absent(),
    this.note = const Value.absent(),
    required double lat,
    required double lng,
    required double accuracyM,
    required DateTime capturedAt,
    this.isMocked = const Value.absent(),
    this.adjLat = const Value.absent(),
    this.adjLng = const Value.absent(),
    this.source = const Value.absent(),
    this.isSacred = const Value.absent(),
    this.attempts = const Value.absent(),
    this.nextRetryAt = const Value.absent(),
    this.lastError = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : localUuid = Value(localUuid),
       ownerUid = Value(ownerUid),
       lat = Value(lat),
       lng = Value(lng),
       accuracyM = Value(accuracyM),
       capturedAt = Value(capturedAt);
  static Insertable<GemSubmission> custom({
    Expression<String>? localUuid,
    Expression<String>? ownerUid,
    Expression<String>? status,
    Expression<String>? serverStatus,
    Expression<String>? serverId,
    Expression<String>? serverNote,
    Expression<String>? name,
    Expression<String>? category,
    Expression<String>? note,
    Expression<double>? lat,
    Expression<double>? lng,
    Expression<double>? accuracyM,
    Expression<DateTime>? capturedAt,
    Expression<bool>? isMocked,
    Expression<double>? adjLat,
    Expression<double>? adjLng,
    Expression<String>? source,
    Expression<bool>? isSacred,
    Expression<int>? attempts,
    Expression<DateTime>? nextRetryAt,
    Expression<String>? lastError,
    Expression<DateTime>? createdAt,
    Expression<DateTime>? updatedAt,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (localUuid != null) 'local_uuid': localUuid,
      if (ownerUid != null) 'owner_uid': ownerUid,
      if (status != null) 'status': status,
      if (serverStatus != null) 'server_status': serverStatus,
      if (serverId != null) 'server_id': serverId,
      if (serverNote != null) 'server_note': serverNote,
      if (name != null) 'name': name,
      if (category != null) 'category': category,
      if (note != null) 'note': note,
      if (lat != null) 'lat': lat,
      if (lng != null) 'lng': lng,
      if (accuracyM != null) 'accuracy_m': accuracyM,
      if (capturedAt != null) 'captured_at': capturedAt,
      if (isMocked != null) 'is_mocked': isMocked,
      if (adjLat != null) 'adj_lat': adjLat,
      if (adjLng != null) 'adj_lng': adjLng,
      if (source != null) 'source': source,
      if (isSacred != null) 'is_sacred': isSacred,
      if (attempts != null) 'attempts': attempts,
      if (nextRetryAt != null) 'next_retry_at': nextRetryAt,
      if (lastError != null) 'last_error': lastError,
      if (createdAt != null) 'created_at': createdAt,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GemSubmissionsCompanion copyWith({
    Value<String>? localUuid,
    Value<String>? ownerUid,
    Value<String>? status,
    Value<String?>? serverStatus,
    Value<String?>? serverId,
    Value<String?>? serverNote,
    Value<String?>? name,
    Value<String?>? category,
    Value<String?>? note,
    Value<double>? lat,
    Value<double>? lng,
    Value<double>? accuracyM,
    Value<DateTime>? capturedAt,
    Value<bool>? isMocked,
    Value<double?>? adjLat,
    Value<double?>? adjLng,
    Value<String>? source,
    Value<bool>? isSacred,
    Value<int>? attempts,
    Value<DateTime?>? nextRetryAt,
    Value<String?>? lastError,
    Value<DateTime>? createdAt,
    Value<DateTime>? updatedAt,
    Value<int>? rowid,
  }) {
    return GemSubmissionsCompanion(
      localUuid: localUuid ?? this.localUuid,
      ownerUid: ownerUid ?? this.ownerUid,
      status: status ?? this.status,
      serverStatus: serverStatus ?? this.serverStatus,
      serverId: serverId ?? this.serverId,
      serverNote: serverNote ?? this.serverNote,
      name: name ?? this.name,
      category: category ?? this.category,
      note: note ?? this.note,
      lat: lat ?? this.lat,
      lng: lng ?? this.lng,
      accuracyM: accuracyM ?? this.accuracyM,
      capturedAt: capturedAt ?? this.capturedAt,
      isMocked: isMocked ?? this.isMocked,
      adjLat: adjLat ?? this.adjLat,
      adjLng: adjLng ?? this.adjLng,
      source: source ?? this.source,
      isSacred: isSacred ?? this.isSacred,
      attempts: attempts ?? this.attempts,
      nextRetryAt: nextRetryAt ?? this.nextRetryAt,
      lastError: lastError ?? this.lastError,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (localUuid.present) {
      map['local_uuid'] = Variable<String>(localUuid.value);
    }
    if (ownerUid.present) {
      map['owner_uid'] = Variable<String>(ownerUid.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (serverStatus.present) {
      map['server_status'] = Variable<String>(serverStatus.value);
    }
    if (serverId.present) {
      map['server_id'] = Variable<String>(serverId.value);
    }
    if (serverNote.present) {
      map['server_note'] = Variable<String>(serverNote.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (lat.present) {
      map['lat'] = Variable<double>(lat.value);
    }
    if (lng.present) {
      map['lng'] = Variable<double>(lng.value);
    }
    if (accuracyM.present) {
      map['accuracy_m'] = Variable<double>(accuracyM.value);
    }
    if (capturedAt.present) {
      map['captured_at'] = Variable<DateTime>(capturedAt.value);
    }
    if (isMocked.present) {
      map['is_mocked'] = Variable<bool>(isMocked.value);
    }
    if (adjLat.present) {
      map['adj_lat'] = Variable<double>(adjLat.value);
    }
    if (adjLng.present) {
      map['adj_lng'] = Variable<double>(adjLng.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (isSacred.present) {
      map['is_sacred'] = Variable<bool>(isSacred.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (nextRetryAt.present) {
      map['next_retry_at'] = Variable<DateTime>(nextRetryAt.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<DateTime>(createdAt.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<DateTime>(updatedAt.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GemSubmissionsCompanion(')
          ..write('localUuid: $localUuid, ')
          ..write('ownerUid: $ownerUid, ')
          ..write('status: $status, ')
          ..write('serverStatus: $serverStatus, ')
          ..write('serverId: $serverId, ')
          ..write('serverNote: $serverNote, ')
          ..write('name: $name, ')
          ..write('category: $category, ')
          ..write('note: $note, ')
          ..write('lat: $lat, ')
          ..write('lng: $lng, ')
          ..write('accuracyM: $accuracyM, ')
          ..write('capturedAt: $capturedAt, ')
          ..write('isMocked: $isMocked, ')
          ..write('adjLat: $adjLat, ')
          ..write('adjLng: $adjLng, ')
          ..write('source: $source, ')
          ..write('isSacred: $isSacred, ')
          ..write('attempts: $attempts, ')
          ..write('nextRetryAt: $nextRetryAt, ')
          ..write('lastError: $lastError, ')
          ..write('createdAt: $createdAt, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $GemPhotosLocalTable extends GemPhotosLocal
    with TableInfo<$GemPhotosLocalTable, GemPhotoLocal> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $GemPhotosLocalTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
    'id',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _localUuidMeta = const VerificationMeta(
    'localUuid',
  );
  @override
  late final GeneratedColumn<String> localUuid = GeneratedColumn<String>(
    'local_uuid',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
    defaultConstraints: GeneratedColumn.constraintIsAlways(
      'REFERENCES gem_submissions (local_uuid) ON DELETE CASCADE',
    ),
  );
  static const VerificationMeta _positionMeta = const VerificationMeta(
    'position',
  );
  @override
  late final GeneratedColumn<int> position = GeneratedColumn<int>(
    'position',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _relPathMeta = const VerificationMeta(
    'relPath',
  );
  @override
  late final GeneratedColumn<String> relPath = GeneratedColumn<String>(
    'rel_path',
    aliasedName,
    false,
    type: DriftSqlType.string,
    requiredDuringInsert: true,
  );
  static const VerificationMeta _bytesMeta = const VerificationMeta('bytes');
  @override
  late final GeneratedColumn<int> bytes = GeneratedColumn<int>(
    'bytes',
    aliasedName,
    false,
    type: DriftSqlType.int,
    requiredDuringInsert: false,
    defaultValue: const Constant(0),
  );
  static const VerificationMeta _uploadedKeyMeta = const VerificationMeta(
    'uploadedKey',
  );
  @override
  late final GeneratedColumn<String> uploadedKey = GeneratedColumn<String>(
    'uploaded_key',
    aliasedName,
    true,
    type: DriftSqlType.string,
    requiredDuringInsert: false,
  );
  @override
  List<GeneratedColumn> get $columns => [
    id,
    localUuid,
    position,
    relPath,
    bytes,
    uploadedKey,
  ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'gem_photos_local';
  @override
  VerificationContext validateIntegrity(
    Insertable<GemPhotoLocal> instance, {
    bool isInserting = false,
  }) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('local_uuid')) {
      context.handle(
        _localUuidMeta,
        localUuid.isAcceptableOrUnknown(data['local_uuid']!, _localUuidMeta),
      );
    } else if (isInserting) {
      context.missing(_localUuidMeta);
    }
    if (data.containsKey('position')) {
      context.handle(
        _positionMeta,
        position.isAcceptableOrUnknown(data['position']!, _positionMeta),
      );
    } else if (isInserting) {
      context.missing(_positionMeta);
    }
    if (data.containsKey('rel_path')) {
      context.handle(
        _relPathMeta,
        relPath.isAcceptableOrUnknown(data['rel_path']!, _relPathMeta),
      );
    } else if (isInserting) {
      context.missing(_relPathMeta);
    }
    if (data.containsKey('bytes')) {
      context.handle(
        _bytesMeta,
        bytes.isAcceptableOrUnknown(data['bytes']!, _bytesMeta),
      );
    }
    if (data.containsKey('uploaded_key')) {
      context.handle(
        _uploadedKeyMeta,
        uploadedKey.isAcceptableOrUnknown(
          data['uploaded_key']!,
          _uploadedKeyMeta,
        ),
      );
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  GemPhotoLocal map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return GemPhotoLocal(
      id: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}id'],
      )!,
      localUuid: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}local_uuid'],
      )!,
      position: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}position'],
      )!,
      relPath: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}rel_path'],
      )!,
      bytes: attachedDatabase.typeMapping.read(
        DriftSqlType.int,
        data['${effectivePrefix}bytes'],
      )!,
      uploadedKey: attachedDatabase.typeMapping.read(
        DriftSqlType.string,
        data['${effectivePrefix}uploaded_key'],
      ),
    );
  }

  @override
  $GemPhotosLocalTable createAlias(String alias) {
    return $GemPhotosLocalTable(attachedDatabase, alias);
  }
}

class GemPhotoLocal extends DataClass implements Insertable<GemPhotoLocal> {
  final String id;
  final String localUuid;
  final int position;
  final String relPath;
  final int bytes;
  final String? uploadedKey;
  const GemPhotoLocal({
    required this.id,
    required this.localUuid,
    required this.position,
    required this.relPath,
    required this.bytes,
    this.uploadedKey,
  });
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['local_uuid'] = Variable<String>(localUuid);
    map['position'] = Variable<int>(position);
    map['rel_path'] = Variable<String>(relPath);
    map['bytes'] = Variable<int>(bytes);
    if (!nullToAbsent || uploadedKey != null) {
      map['uploaded_key'] = Variable<String>(uploadedKey);
    }
    return map;
  }

  GemPhotosLocalCompanion toCompanion(bool nullToAbsent) {
    return GemPhotosLocalCompanion(
      id: Value(id),
      localUuid: Value(localUuid),
      position: Value(position),
      relPath: Value(relPath),
      bytes: Value(bytes),
      uploadedKey: uploadedKey == null && nullToAbsent
          ? const Value.absent()
          : Value(uploadedKey),
    );
  }

  factory GemPhotoLocal.fromJson(
    Map<String, dynamic> json, {
    ValueSerializer? serializer,
  }) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return GemPhotoLocal(
      id: serializer.fromJson<String>(json['id']),
      localUuid: serializer.fromJson<String>(json['localUuid']),
      position: serializer.fromJson<int>(json['position']),
      relPath: serializer.fromJson<String>(json['relPath']),
      bytes: serializer.fromJson<int>(json['bytes']),
      uploadedKey: serializer.fromJson<String?>(json['uploadedKey']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'localUuid': serializer.toJson<String>(localUuid),
      'position': serializer.toJson<int>(position),
      'relPath': serializer.toJson<String>(relPath),
      'bytes': serializer.toJson<int>(bytes),
      'uploadedKey': serializer.toJson<String?>(uploadedKey),
    };
  }

  GemPhotoLocal copyWith({
    String? id,
    String? localUuid,
    int? position,
    String? relPath,
    int? bytes,
    Value<String?> uploadedKey = const Value.absent(),
  }) => GemPhotoLocal(
    id: id ?? this.id,
    localUuid: localUuid ?? this.localUuid,
    position: position ?? this.position,
    relPath: relPath ?? this.relPath,
    bytes: bytes ?? this.bytes,
    uploadedKey: uploadedKey.present ? uploadedKey.value : this.uploadedKey,
  );
  GemPhotoLocal copyWithCompanion(GemPhotosLocalCompanion data) {
    return GemPhotoLocal(
      id: data.id.present ? data.id.value : this.id,
      localUuid: data.localUuid.present ? data.localUuid.value : this.localUuid,
      position: data.position.present ? data.position.value : this.position,
      relPath: data.relPath.present ? data.relPath.value : this.relPath,
      bytes: data.bytes.present ? data.bytes.value : this.bytes,
      uploadedKey: data.uploadedKey.present
          ? data.uploadedKey.value
          : this.uploadedKey,
    );
  }

  @override
  String toString() {
    return (StringBuffer('GemPhotoLocal(')
          ..write('id: $id, ')
          ..write('localUuid: $localUuid, ')
          ..write('position: $position, ')
          ..write('relPath: $relPath, ')
          ..write('bytes: $bytes, ')
          ..write('uploadedKey: $uploadedKey')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, localUuid, position, relPath, bytes, uploadedKey);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is GemPhotoLocal &&
          other.id == this.id &&
          other.localUuid == this.localUuid &&
          other.position == this.position &&
          other.relPath == this.relPath &&
          other.bytes == this.bytes &&
          other.uploadedKey == this.uploadedKey);
}

class GemPhotosLocalCompanion extends UpdateCompanion<GemPhotoLocal> {
  final Value<String> id;
  final Value<String> localUuid;
  final Value<int> position;
  final Value<String> relPath;
  final Value<int> bytes;
  final Value<String?> uploadedKey;
  final Value<int> rowid;
  const GemPhotosLocalCompanion({
    this.id = const Value.absent(),
    this.localUuid = const Value.absent(),
    this.position = const Value.absent(),
    this.relPath = const Value.absent(),
    this.bytes = const Value.absent(),
    this.uploadedKey = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  GemPhotosLocalCompanion.insert({
    required String id,
    required String localUuid,
    required int position,
    required String relPath,
    this.bytes = const Value.absent(),
    this.uploadedKey = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id),
       localUuid = Value(localUuid),
       position = Value(position),
       relPath = Value(relPath);
  static Insertable<GemPhotoLocal> custom({
    Expression<String>? id,
    Expression<String>? localUuid,
    Expression<int>? position,
    Expression<String>? relPath,
    Expression<int>? bytes,
    Expression<String>? uploadedKey,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (localUuid != null) 'local_uuid': localUuid,
      if (position != null) 'position': position,
      if (relPath != null) 'rel_path': relPath,
      if (bytes != null) 'bytes': bytes,
      if (uploadedKey != null) 'uploaded_key': uploadedKey,
      if (rowid != null) 'rowid': rowid,
    });
  }

  GemPhotosLocalCompanion copyWith({
    Value<String>? id,
    Value<String>? localUuid,
    Value<int>? position,
    Value<String>? relPath,
    Value<int>? bytes,
    Value<String?>? uploadedKey,
    Value<int>? rowid,
  }) {
    return GemPhotosLocalCompanion(
      id: id ?? this.id,
      localUuid: localUuid ?? this.localUuid,
      position: position ?? this.position,
      relPath: relPath ?? this.relPath,
      bytes: bytes ?? this.bytes,
      uploadedKey: uploadedKey ?? this.uploadedKey,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (localUuid.present) {
      map['local_uuid'] = Variable<String>(localUuid.value);
    }
    if (position.present) {
      map['position'] = Variable<int>(position.value);
    }
    if (relPath.present) {
      map['rel_path'] = Variable<String>(relPath.value);
    }
    if (bytes.present) {
      map['bytes'] = Variable<int>(bytes.value);
    }
    if (uploadedKey.present) {
      map['uploaded_key'] = Variable<String>(uploadedKey.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('GemPhotosLocalCompanion(')
          ..write('id: $id, ')
          ..write('localUuid: $localUuid, ')
          ..write('position: $position, ')
          ..write('relPath: $relPath, ')
          ..write('bytes: $bytes, ')
          ..write('uploadedKey: $uploadedKey, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$AppDatabase extends GeneratedDatabase {
  _$AppDatabase(QueryExecutor e) : super(e);
  $AppDatabaseManager get managers => $AppDatabaseManager(this);
  late final $GemSubmissionsTable gemSubmissions = $GemSubmissionsTable(this);
  late final $GemPhotosLocalTable gemPhotosLocal = $GemPhotosLocalTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
    gemSubmissions,
    gemPhotosLocal,
  ];
  @override
  StreamQueryUpdateRules get streamUpdateRules => const StreamQueryUpdateRules([
    WritePropagation(
      on: TableUpdateQuery.onTableName(
        'gem_submissions',
        limitUpdateKind: UpdateKind.delete,
      ),
      result: [TableUpdate('gem_photos_local', kind: UpdateKind.delete)],
    ),
  ]);
}

typedef $$GemSubmissionsTableCreateCompanionBuilder =
    GemSubmissionsCompanion Function({
      required String localUuid,
      required String ownerUid,
      Value<String> status,
      Value<String?> serverStatus,
      Value<String?> serverId,
      Value<String?> serverNote,
      Value<String?> name,
      Value<String?> category,
      Value<String?> note,
      required double lat,
      required double lng,
      required double accuracyM,
      required DateTime capturedAt,
      Value<bool> isMocked,
      Value<double?> adjLat,
      Value<double?> adjLng,
      Value<String> source,
      Value<bool> isSacred,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String?> lastError,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });
typedef $$GemSubmissionsTableUpdateCompanionBuilder =
    GemSubmissionsCompanion Function({
      Value<String> localUuid,
      Value<String> ownerUid,
      Value<String> status,
      Value<String?> serverStatus,
      Value<String?> serverId,
      Value<String?> serverNote,
      Value<String?> name,
      Value<String?> category,
      Value<String?> note,
      Value<double> lat,
      Value<double> lng,
      Value<double> accuracyM,
      Value<DateTime> capturedAt,
      Value<bool> isMocked,
      Value<double?> adjLat,
      Value<double?> adjLng,
      Value<String> source,
      Value<bool> isSacred,
      Value<int> attempts,
      Value<DateTime?> nextRetryAt,
      Value<String?> lastError,
      Value<DateTime> createdAt,
      Value<DateTime> updatedAt,
      Value<int> rowid,
    });

final class $$GemSubmissionsTableReferences
    extends BaseReferences<_$AppDatabase, $GemSubmissionsTable, GemSubmission> {
  $$GemSubmissionsTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static MultiTypedResultKey<$GemPhotosLocalTable, List<GemPhotoLocal>>
  _gemPhotosLocalRefsTable(_$AppDatabase db) => MultiTypedResultKey.fromTable(
    db.gemPhotosLocal,
    aliasName: 'gem_submissions__local_uuid__gem_photos_local__local_uuid',
  );

  $$GemPhotosLocalTableProcessedTableManager get gemPhotosLocalRefs {
    final manager = $$GemPhotosLocalTableTableManager($_db, $_db.gemPhotosLocal)
        .filter(
          (f) => f.localUuid.localUuid.sqlEquals(
            $_itemColumn<String>('local_uuid')!,
          ),
        );

    final cache = $_typedResult.readTableOrNull(_gemPhotosLocalRefsTable($_db));
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: cache),
    );
  }
}

class $$GemSubmissionsTableFilterComposer
    extends Composer<_$AppDatabase, $GemSubmissionsTable> {
  $$GemSubmissionsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get localUuid => $composableBuilder(
    column: $table.localUuid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get serverNote => $composableBuilder(
    column: $table.serverNote,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isMocked => $composableBuilder(
    column: $table.isMocked,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get adjLat => $composableBuilder(
    column: $table.adjLat,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<double> get adjLng => $composableBuilder(
    column: $table.adjLng,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<bool> get isSacred => $composableBuilder(
    column: $table.isSacred,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnFilters(column),
  );

  Expression<bool> gemPhotosLocalRefs(
    Expression<bool> Function($$GemPhotosLocalTableFilterComposer f) f,
  ) {
    final $$GemPhotosLocalTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.localUuid,
      referencedTable: $db.gemPhotosLocal,
      getReferencedColumn: (t) => t.localUuid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GemPhotosLocalTableFilterComposer(
            $db: $db,
            $table: $db.gemPhotosLocal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GemSubmissionsTableOrderingComposer
    extends Composer<_$AppDatabase, $GemSubmissionsTable> {
  $$GemSubmissionsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get localUuid => $composableBuilder(
    column: $table.localUuid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get ownerUid => $composableBuilder(
    column: $table.ownerUid,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get status => $composableBuilder(
    column: $table.status,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverId => $composableBuilder(
    column: $table.serverId,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get serverNote => $composableBuilder(
    column: $table.serverNote,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get name => $composableBuilder(
    column: $table.name,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get category => $composableBuilder(
    column: $table.category,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get note => $composableBuilder(
    column: $table.note,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lat => $composableBuilder(
    column: $table.lat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get lng => $composableBuilder(
    column: $table.lng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get accuracyM => $composableBuilder(
    column: $table.accuracyM,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isMocked => $composableBuilder(
    column: $table.isMocked,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get adjLat => $composableBuilder(
    column: $table.adjLat,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<double> get adjLng => $composableBuilder(
    column: $table.adjLng,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get source => $composableBuilder(
    column: $table.source,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<bool> get isSacred => $composableBuilder(
    column: $table.isSacred,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get attempts => $composableBuilder(
    column: $table.attempts,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get lastError => $composableBuilder(
    column: $table.lastError,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get createdAt => $composableBuilder(
    column: $table.createdAt,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<DateTime> get updatedAt => $composableBuilder(
    column: $table.updatedAt,
    builder: (column) => ColumnOrderings(column),
  );
}

class $$GemSubmissionsTableAnnotationComposer
    extends Composer<_$AppDatabase, $GemSubmissionsTable> {
  $$GemSubmissionsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get localUuid =>
      $composableBuilder(column: $table.localUuid, builder: (column) => column);

  GeneratedColumn<String> get ownerUid =>
      $composableBuilder(column: $table.ownerUid, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get serverStatus => $composableBuilder(
    column: $table.serverStatus,
    builder: (column) => column,
  );

  GeneratedColumn<String> get serverId =>
      $composableBuilder(column: $table.serverId, builder: (column) => column);

  GeneratedColumn<String> get serverNote => $composableBuilder(
    column: $table.serverNote,
    builder: (column) => column,
  );

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<double> get lat =>
      $composableBuilder(column: $table.lat, builder: (column) => column);

  GeneratedColumn<double> get lng =>
      $composableBuilder(column: $table.lng, builder: (column) => column);

  GeneratedColumn<double> get accuracyM =>
      $composableBuilder(column: $table.accuracyM, builder: (column) => column);

  GeneratedColumn<DateTime> get capturedAt => $composableBuilder(
    column: $table.capturedAt,
    builder: (column) => column,
  );

  GeneratedColumn<bool> get isMocked =>
      $composableBuilder(column: $table.isMocked, builder: (column) => column);

  GeneratedColumn<double> get adjLat =>
      $composableBuilder(column: $table.adjLat, builder: (column) => column);

  GeneratedColumn<double> get adjLng =>
      $composableBuilder(column: $table.adjLng, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<bool> get isSacred =>
      $composableBuilder(column: $table.isSacred, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<DateTime> get nextRetryAt => $composableBuilder(
    column: $table.nextRetryAt,
    builder: (column) => column,
  );

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<DateTime> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<DateTime> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  Expression<T> gemPhotosLocalRefs<T extends Object>(
    Expression<T> Function($$GemPhotosLocalTableAnnotationComposer a) f,
  ) {
    final $$GemPhotosLocalTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.localUuid,
      referencedTable: $db.gemPhotosLocal,
      getReferencedColumn: (t) => t.localUuid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GemPhotosLocalTableAnnotationComposer(
            $db: $db,
            $table: $db.gemPhotosLocal,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return f(composer);
  }
}

class $$GemSubmissionsTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GemSubmissionsTable,
          GemSubmission,
          $$GemSubmissionsTableFilterComposer,
          $$GemSubmissionsTableOrderingComposer,
          $$GemSubmissionsTableAnnotationComposer,
          $$GemSubmissionsTableCreateCompanionBuilder,
          $$GemSubmissionsTableUpdateCompanionBuilder,
          (GemSubmission, $$GemSubmissionsTableReferences),
          GemSubmission,
          PrefetchHooks Function({bool gemPhotosLocalRefs})
        > {
  $$GemSubmissionsTableTableManager(
    _$AppDatabase db,
    $GemSubmissionsTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GemSubmissionsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GemSubmissionsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GemSubmissionsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> localUuid = const Value.absent(),
                Value<String> ownerUid = const Value.absent(),
                Value<String> status = const Value.absent(),
                Value<String?> serverStatus = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> serverNote = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String?> note = const Value.absent(),
                Value<double> lat = const Value.absent(),
                Value<double> lng = const Value.absent(),
                Value<double> accuracyM = const Value.absent(),
                Value<DateTime> capturedAt = const Value.absent(),
                Value<bool> isMocked = const Value.absent(),
                Value<double?> adjLat = const Value.absent(),
                Value<double?> adjLng = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool> isSacred = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GemSubmissionsCompanion(
                localUuid: localUuid,
                ownerUid: ownerUid,
                status: status,
                serverStatus: serverStatus,
                serverId: serverId,
                serverNote: serverNote,
                name: name,
                category: category,
                note: note,
                lat: lat,
                lng: lng,
                accuracyM: accuracyM,
                capturedAt: capturedAt,
                isMocked: isMocked,
                adjLat: adjLat,
                adjLng: adjLng,
                source: source,
                isSacred: isSacred,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String localUuid,
                required String ownerUid,
                Value<String> status = const Value.absent(),
                Value<String?> serverStatus = const Value.absent(),
                Value<String?> serverId = const Value.absent(),
                Value<String?> serverNote = const Value.absent(),
                Value<String?> name = const Value.absent(),
                Value<String?> category = const Value.absent(),
                Value<String?> note = const Value.absent(),
                required double lat,
                required double lng,
                required double accuracyM,
                required DateTime capturedAt,
                Value<bool> isMocked = const Value.absent(),
                Value<double?> adjLat = const Value.absent(),
                Value<double?> adjLng = const Value.absent(),
                Value<String> source = const Value.absent(),
                Value<bool> isSacred = const Value.absent(),
                Value<int> attempts = const Value.absent(),
                Value<DateTime?> nextRetryAt = const Value.absent(),
                Value<String?> lastError = const Value.absent(),
                Value<DateTime> createdAt = const Value.absent(),
                Value<DateTime> updatedAt = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GemSubmissionsCompanion.insert(
                localUuid: localUuid,
                ownerUid: ownerUid,
                status: status,
                serverStatus: serverStatus,
                serverId: serverId,
                serverNote: serverNote,
                name: name,
                category: category,
                note: note,
                lat: lat,
                lng: lng,
                accuracyM: accuracyM,
                capturedAt: capturedAt,
                isMocked: isMocked,
                adjLat: adjLat,
                adjLng: adjLng,
                source: source,
                isSacred: isSacred,
                attempts: attempts,
                nextRetryAt: nextRetryAt,
                lastError: lastError,
                createdAt: createdAt,
                updatedAt: updatedAt,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GemSubmissionsTable, GemSubmission>(table),
                  $$GemSubmissionsTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({gemPhotosLocalRefs = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [
                if (gemPhotosLocalRefs) db.gemPhotosLocal,
              ],
              addJoins: null,
              getPrefetchedDataCallback: (items) async {
                return [
                  if (gemPhotosLocalRefs)
                    await $_getPrefetchedDataByColumns<
                      GemSubmission,
                      $GemSubmissionsTable,
                      GemPhotoLocal,
                      $GemPhotosLocalTable
                    >(
                      currentTable: table,
                      referencedTable: $$GemSubmissionsTableReferences
                          ._gemPhotosLocalRefsTable(db),
                      managerFromTypedResult: (p0) =>
                          $$GemSubmissionsTableReferences(
                            db,
                            table,
                            p0,
                          ).gemPhotosLocalRefs,
                      currentColumn: 'local_uuid',
                      referencedColumn: 'local_uuid',
                      typedResults: items,
                    ),
                ];
              },
            );
          },
        ),
      );
}

typedef $$GemSubmissionsTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GemSubmissionsTable,
      GemSubmission,
      $$GemSubmissionsTableFilterComposer,
      $$GemSubmissionsTableOrderingComposer,
      $$GemSubmissionsTableAnnotationComposer,
      $$GemSubmissionsTableCreateCompanionBuilder,
      $$GemSubmissionsTableUpdateCompanionBuilder,
      (GemSubmission, $$GemSubmissionsTableReferences),
      GemSubmission,
      PrefetchHooks Function({bool gemPhotosLocalRefs})
    >;
typedef $$GemPhotosLocalTableCreateCompanionBuilder =
    GemPhotosLocalCompanion Function({
      required String id,
      required String localUuid,
      required int position,
      required String relPath,
      Value<int> bytes,
      Value<String?> uploadedKey,
      Value<int> rowid,
    });
typedef $$GemPhotosLocalTableUpdateCompanionBuilder =
    GemPhotosLocalCompanion Function({
      Value<String> id,
      Value<String> localUuid,
      Value<int> position,
      Value<String> relPath,
      Value<int> bytes,
      Value<String?> uploadedKey,
      Value<int> rowid,
    });

final class $$GemPhotosLocalTableReferences
    extends BaseReferences<_$AppDatabase, $GemPhotosLocalTable, GemPhotoLocal> {
  $$GemPhotosLocalTableReferences(
    super.$_db,
    super.$_table,
    super.$_typedResult,
  );

  static $GemSubmissionsTable _localUuidTable(_$AppDatabase db) => db
      .gemSubmissions
      .createAlias('gem_photos_local__local_uuid__gem_submissions__local_uuid');

  $$GemSubmissionsTableProcessedTableManager get localUuid {
    final $_column = $_itemColumn<String>('local_uuid')!;

    final manager = $$GemSubmissionsTableTableManager(
      $_db,
      $_db.gemSubmissions,
    ).filter((f) => f.localUuid.sqlEquals($_column));
    final item = $_typedResult.readTableOrNull(_localUuidTable($_db));
    if (item == null) return manager;
    return ProcessedTableManager(
      manager.$state.copyWith(prefetchedData: [item]),
    );
  }
}

class $$GemPhotosLocalTableFilterComposer
    extends Composer<_$AppDatabase, $GemPhotosLocalTable> {
  $$GemPhotosLocalTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnFilters(column),
  );

  ColumnFilters<String> get uploadedKey => $composableBuilder(
    column: $table.uploadedKey,
    builder: (column) => ColumnFilters(column),
  );

  $$GemSubmissionsTableFilterComposer get localUuid {
    final $$GemSubmissionsTableFilterComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.localUuid,
      referencedTable: $db.gemSubmissions,
      getReferencedColumn: (t) => t.localUuid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GemSubmissionsTableFilterComposer(
            $db: $db,
            $table: $db.gemSubmissions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GemPhotosLocalTableOrderingComposer
    extends Composer<_$AppDatabase, $GemPhotosLocalTable> {
  $$GemPhotosLocalTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
    column: $table.id,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get position => $composableBuilder(
    column: $table.position,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get relPath => $composableBuilder(
    column: $table.relPath,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<int> get bytes => $composableBuilder(
    column: $table.bytes,
    builder: (column) => ColumnOrderings(column),
  );

  ColumnOrderings<String> get uploadedKey => $composableBuilder(
    column: $table.uploadedKey,
    builder: (column) => ColumnOrderings(column),
  );

  $$GemSubmissionsTableOrderingComposer get localUuid {
    final $$GemSubmissionsTableOrderingComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.localUuid,
      referencedTable: $db.gemSubmissions,
      getReferencedColumn: (t) => t.localUuid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GemSubmissionsTableOrderingComposer(
            $db: $db,
            $table: $db.gemSubmissions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GemPhotosLocalTableAnnotationComposer
    extends Composer<_$AppDatabase, $GemPhotosLocalTable> {
  $$GemPhotosLocalTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get position =>
      $composableBuilder(column: $table.position, builder: (column) => column);

  GeneratedColumn<String> get relPath =>
      $composableBuilder(column: $table.relPath, builder: (column) => column);

  GeneratedColumn<int> get bytes =>
      $composableBuilder(column: $table.bytes, builder: (column) => column);

  GeneratedColumn<String> get uploadedKey => $composableBuilder(
    column: $table.uploadedKey,
    builder: (column) => column,
  );

  $$GemSubmissionsTableAnnotationComposer get localUuid {
    final $$GemSubmissionsTableAnnotationComposer composer = $composerBuilder(
      composer: this,
      getCurrentColumn: (t) => t.localUuid,
      referencedTable: $db.gemSubmissions,
      getReferencedColumn: (t) => t.localUuid,
      builder:
          (
            joinBuilder, {
            $addJoinBuilderToRootComposer,
            $removeJoinBuilderFromRootComposer,
          }) => $$GemSubmissionsTableAnnotationComposer(
            $db: $db,
            $table: $db.gemSubmissions,
            $addJoinBuilderToRootComposer: $addJoinBuilderToRootComposer,
            joinBuilder: joinBuilder,
            $removeJoinBuilderFromRootComposer:
                $removeJoinBuilderFromRootComposer,
          ),
    );
    return composer;
  }
}

class $$GemPhotosLocalTableTableManager
    extends
        RootTableManager<
          _$AppDatabase,
          $GemPhotosLocalTable,
          GemPhotoLocal,
          $$GemPhotosLocalTableFilterComposer,
          $$GemPhotosLocalTableOrderingComposer,
          $$GemPhotosLocalTableAnnotationComposer,
          $$GemPhotosLocalTableCreateCompanionBuilder,
          $$GemPhotosLocalTableUpdateCompanionBuilder,
          (GemPhotoLocal, $$GemPhotosLocalTableReferences),
          GemPhotoLocal,
          PrefetchHooks Function({bool localUuid})
        > {
  $$GemPhotosLocalTableTableManager(
    _$AppDatabase db,
    $GemPhotosLocalTable table,
  ) : super(
        TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$GemPhotosLocalTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$GemPhotosLocalTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$GemPhotosLocalTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback:
              ({
                Value<String> id = const Value.absent(),
                Value<String> localUuid = const Value.absent(),
                Value<int> position = const Value.absent(),
                Value<String> relPath = const Value.absent(),
                Value<int> bytes = const Value.absent(),
                Value<String?> uploadedKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GemPhotosLocalCompanion(
                id: id,
                localUuid: localUuid,
                position: position,
                relPath: relPath,
                bytes: bytes,
                uploadedKey: uploadedKey,
                rowid: rowid,
              ),
          createCompanionCallback:
              ({
                required String id,
                required String localUuid,
                required int position,
                required String relPath,
                Value<int> bytes = const Value.absent(),
                Value<String?> uploadedKey = const Value.absent(),
                Value<int> rowid = const Value.absent(),
              }) => GemPhotosLocalCompanion.insert(
                id: id,
                localUuid: localUuid,
                position: position,
                relPath: relPath,
                bytes: bytes,
                uploadedKey: uploadedKey,
                rowid: rowid,
              ),
          withReferenceMapper: (p0) => p0
              .map(
                (e) => (
                  e.readTable<$GemPhotosLocalTable, GemPhotoLocal>(table),
                  $$GemPhotosLocalTableReferences(db, table, e),
                ),
              )
              .toList(),
          prefetchHooksCallback: ({localUuid = false}) {
            return PrefetchHooks(
              db: db,
              explicitlyWatchedTables: [],
              addJoins:
                  <
                    T extends TableManagerState<
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic,
                      dynamic
                    >
                  >(state) {
                    if (localUuid) {
                      state = state.withJoin(
                        currentTable: table,
                        currentColumn: table.localUuid,
                        referencedTable: $$GemPhotosLocalTableReferences
                            ._localUuidTable(db),
                        referencedColumn: $$GemPhotosLocalTableReferences
                            ._localUuidTable(db)
                            .localUuid,
                      ) as T;
                    }

                    return state;
                  },
              getPrefetchedDataCallback: (items) async {
                return [];
              },
            );
          },
        ),
      );
}

typedef $$GemPhotosLocalTableProcessedTableManager =
    ProcessedTableManager<
      _$AppDatabase,
      $GemPhotosLocalTable,
      GemPhotoLocal,
      $$GemPhotosLocalTableFilterComposer,
      $$GemPhotosLocalTableOrderingComposer,
      $$GemPhotosLocalTableAnnotationComposer,
      $$GemPhotosLocalTableCreateCompanionBuilder,
      $$GemPhotosLocalTableUpdateCompanionBuilder,
      (GemPhotoLocal, $$GemPhotosLocalTableReferences),
      GemPhotoLocal,
      PrefetchHooks Function({bool localUuid})
    >;

class $AppDatabaseManager {
  final _$AppDatabase _db;
  $AppDatabaseManager(this._db);
  $$GemSubmissionsTableTableManager get gemSubmissions =>
      $$GemSubmissionsTableTableManager(_db, _db.gemSubmissions);
  $$GemPhotosLocalTableTableManager get gemPhotosLocal =>
      $$GemPhotosLocalTableTableManager(_db, _db.gemPhotosLocal);
}
