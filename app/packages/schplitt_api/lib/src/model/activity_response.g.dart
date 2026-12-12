// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ActivityResponse extends ActivityResponse {
  @override
  final int id;
  @override
  final DateTime at;
  @override
  final String? actorId;
  @override
  final ActivityAgentResponse? agent;
  @override
  final ActivityEventDto event;
  @override
  final String objectId;
  @override
  final SnapshotResponse? before;
  @override
  final SnapshotResponse after;
  @override
  final BuiltList<ActivityFieldDto> changes;

  factory _$ActivityResponse([
    void Function(ActivityResponseBuilder)? updates,
  ]) => (ActivityResponseBuilder()..update(updates))._build();

  _$ActivityResponse._({
    required this.id,
    required this.at,
    this.actorId,
    this.agent,
    required this.event,
    required this.objectId,
    this.before,
    required this.after,
    required this.changes,
  }) : super._();
  @override
  ActivityResponse rebuild(void Function(ActivityResponseBuilder) updates) =>
      (toBuilder()..update(updates)).build();

  @override
  ActivityResponseBuilder toBuilder() =>
      ActivityResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ActivityResponse &&
        id == other.id &&
        at == other.at &&
        actorId == other.actorId &&
        agent == other.agent &&
        event == other.event &&
        objectId == other.objectId &&
        before == other.before &&
        after == other.after &&
        changes == other.changes;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, at.hashCode);
    _$hash = $jc(_$hash, actorId.hashCode);
    _$hash = $jc(_$hash, agent.hashCode);
    _$hash = $jc(_$hash, event.hashCode);
    _$hash = $jc(_$hash, objectId.hashCode);
    _$hash = $jc(_$hash, before.hashCode);
    _$hash = $jc(_$hash, after.hashCode);
    _$hash = $jc(_$hash, changes.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ActivityResponse')
          ..add('id', id)
          ..add('at', at)
          ..add('actorId', actorId)
          ..add('agent', agent)
          ..add('event', event)
          ..add('objectId', objectId)
          ..add('before', before)
          ..add('after', after)
          ..add('changes', changes))
        .toString();
  }
}

class ActivityResponseBuilder
    implements Builder<ActivityResponse, ActivityResponseBuilder> {
  _$ActivityResponse? _$v;

  int? _id;
  int? get id => _$this._id;
  set id(int? id) => _$this._id = id;

  DateTime? _at;
  DateTime? get at => _$this._at;
  set at(DateTime? at) => _$this._at = at;

  String? _actorId;
  String? get actorId => _$this._actorId;
  set actorId(String? actorId) => _$this._actorId = actorId;

  ActivityAgentResponseBuilder? _agent;
  ActivityAgentResponseBuilder get agent =>
      _$this._agent ??= ActivityAgentResponseBuilder();
  set agent(ActivityAgentResponseBuilder? agent) => _$this._agent = agent;

  ActivityEventDto? _event;
  ActivityEventDto? get event => _$this._event;
  set event(ActivityEventDto? event) => _$this._event = event;

  String? _objectId;
  String? get objectId => _$this._objectId;
  set objectId(String? objectId) => _$this._objectId = objectId;

  SnapshotResponseBuilder? _before;
  SnapshotResponseBuilder get before =>
      _$this._before ??= SnapshotResponseBuilder();
  set before(SnapshotResponseBuilder? before) => _$this._before = before;

  SnapshotResponseBuilder? _after;
  SnapshotResponseBuilder get after =>
      _$this._after ??= SnapshotResponseBuilder();
  set after(SnapshotResponseBuilder? after) => _$this._after = after;

  ListBuilder<ActivityFieldDto>? _changes;
  ListBuilder<ActivityFieldDto> get changes =>
      _$this._changes ??= ListBuilder<ActivityFieldDto>();
  set changes(ListBuilder<ActivityFieldDto>? changes) =>
      _$this._changes = changes;

  ActivityResponseBuilder() {
    ActivityResponse._defaults(this);
  }

  ActivityResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _at = $v.at;
      _actorId = $v.actorId;
      _agent = $v.agent?.toBuilder();
      _event = $v.event;
      _objectId = $v.objectId;
      _before = $v.before?.toBuilder();
      _after = $v.after.toBuilder();
      _changes = $v.changes.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ActivityResponse other) {
    _$v = other as _$ActivityResponse;
  }

  @override
  void update(void Function(ActivityResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ActivityResponse build() => _build();

  _$ActivityResponse _build() {
    _$ActivityResponse _$result;
    try {
      _$result =
          _$v ??
          _$ActivityResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'ActivityResponse',
              'id',
            ),
            at: BuiltValueNullFieldError.checkNotNull(
              at,
              r'ActivityResponse',
              'at',
            ),
            actorId: actorId,
            agent: _agent?.build(),
            event: BuiltValueNullFieldError.checkNotNull(
              event,
              r'ActivityResponse',
              'event',
            ),
            objectId: BuiltValueNullFieldError.checkNotNull(
              objectId,
              r'ActivityResponse',
              'objectId',
            ),
            before: _before?.build(),
            after: after.build(),
            changes: changes.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'agent';
        _agent?.build();

        _$failedField = 'before';
        _before?.build();
        _$failedField = 'after';
        after.build();
        _$failedField = 'changes';
        changes.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'ActivityResponse',
          _$failedField,
          e.toString(),
        );
      }
      rethrow;
    }
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
