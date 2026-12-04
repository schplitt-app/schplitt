// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'mutation_result_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$MutationResultResponse extends MutationResultResponse {
  @override
  final String id;
  @override
  final MutationOutcome outcome;
  @override
  final Problem? problem;

  factory _$MutationResultResponse([
    void Function(MutationResultResponseBuilder)? updates,
  ]) => (MutationResultResponseBuilder()..update(updates))._build();

  _$MutationResultResponse._({
    required this.id,
    required this.outcome,
    this.problem,
  }) : super._();
  @override
  MutationResultResponse rebuild(
    void Function(MutationResultResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  MutationResultResponseBuilder toBuilder() =>
      MutationResultResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is MutationResultResponse &&
        id == other.id &&
        outcome == other.outcome &&
        problem == other.problem;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, id.hashCode);
    _$hash = $jc(_$hash, outcome.hashCode);
    _$hash = $jc(_$hash, problem.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'MutationResultResponse')
          ..add('id', id)
          ..add('outcome', outcome)
          ..add('problem', problem))
        .toString();
  }
}

class MutationResultResponseBuilder
    implements Builder<MutationResultResponse, MutationResultResponseBuilder> {
  _$MutationResultResponse? _$v;

  String? _id;
  String? get id => _$this._id;
  set id(String? id) => _$this._id = id;

  MutationOutcome? _outcome;
  MutationOutcome? get outcome => _$this._outcome;
  set outcome(MutationOutcome? outcome) => _$this._outcome = outcome;

  ProblemBuilder? _problem;
  ProblemBuilder get problem => _$this._problem ??= ProblemBuilder();
  set problem(ProblemBuilder? problem) => _$this._problem = problem;

  MutationResultResponseBuilder() {
    MutationResultResponse._defaults(this);
  }

  MutationResultResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _id = $v.id;
      _outcome = $v.outcome;
      _problem = $v.problem?.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(MutationResultResponse other) {
    _$v = other as _$MutationResultResponse;
  }

  @override
  void update(void Function(MutationResultResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  MutationResultResponse build() => _build();

  _$MutationResultResponse _build() {
    _$MutationResultResponse _$result;
    try {
      _$result =
          _$v ??
          _$MutationResultResponse._(
            id: BuiltValueNullFieldError.checkNotNull(
              id,
              r'MutationResultResponse',
              'id',
            ),
            outcome: BuiltValueNullFieldError.checkNotNull(
              outcome,
              r'MutationResultResponse',
              'outcome',
            ),
            problem: _problem?.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'problem';
        _problem?.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'MutationResultResponse',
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
