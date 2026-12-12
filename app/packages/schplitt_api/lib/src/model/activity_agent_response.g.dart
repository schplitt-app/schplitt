// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_agent_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ActivityAgentResponse extends ActivityAgentResponse {
  @override
  final ActivityAgentKindDto kind;
  @override
  final String? name;

  factory _$ActivityAgentResponse([
    void Function(ActivityAgentResponseBuilder)? updates,
  ]) => (ActivityAgentResponseBuilder()..update(updates))._build();

  _$ActivityAgentResponse._({required this.kind, this.name}) : super._();
  @override
  ActivityAgentResponse rebuild(
    void Function(ActivityAgentResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ActivityAgentResponseBuilder toBuilder() =>
      ActivityAgentResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ActivityAgentResponse &&
        kind == other.kind &&
        name == other.name;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, kind.hashCode);
    _$hash = $jc(_$hash, name.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ActivityAgentResponse')
          ..add('kind', kind)
          ..add('name', name))
        .toString();
  }
}

class ActivityAgentResponseBuilder
    implements Builder<ActivityAgentResponse, ActivityAgentResponseBuilder> {
  _$ActivityAgentResponse? _$v;

  ActivityAgentKindDto? _kind;
  ActivityAgentKindDto? get kind => _$this._kind;
  set kind(ActivityAgentKindDto? kind) => _$this._kind = kind;

  String? _name;
  String? get name => _$this._name;
  set name(String? name) => _$this._name = name;

  ActivityAgentResponseBuilder() {
    ActivityAgentResponse._defaults(this);
  }

  ActivityAgentResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _kind = $v.kind;
      _name = $v.name;
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ActivityAgentResponse other) {
    _$v = other as _$ActivityAgentResponse;
  }

  @override
  void update(void Function(ActivityAgentResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ActivityAgentResponse build() => _build();

  _$ActivityAgentResponse _build() {
    final _$result =
        _$v ??
        _$ActivityAgentResponse._(
          kind: BuiltValueNullFieldError.checkNotNull(
            kind,
            r'ActivityAgentResponse',
            'kind',
          ),
          name: name,
        );
    replace(_$result);
    return _$result;
  }
}

// ignore_for_file: deprecated_member_use_from_same_package,type=lint
