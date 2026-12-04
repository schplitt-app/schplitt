// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'activity_page_response.dart';

// **************************************************************************
// BuiltValueGenerator
// **************************************************************************

class _$ActivityPageResponse extends ActivityPageResponse {
  @override
  final BuiltList<ActivityResponse> activities;
  @override
  final String? nextCursor;
  @override
  final BuiltList<ActivityMemberResponse> members;
  @override
  final BuiltList<CategoryResponse> categories;

  factory _$ActivityPageResponse([
    void Function(ActivityPageResponseBuilder)? updates,
  ]) => (ActivityPageResponseBuilder()..update(updates))._build();

  _$ActivityPageResponse._({
    required this.activities,
    this.nextCursor,
    required this.members,
    required this.categories,
  }) : super._();
  @override
  ActivityPageResponse rebuild(
    void Function(ActivityPageResponseBuilder) updates,
  ) => (toBuilder()..update(updates)).build();

  @override
  ActivityPageResponseBuilder toBuilder() =>
      ActivityPageResponseBuilder()..replace(this);

  @override
  bool operator ==(Object other) {
    if (identical(other, this)) return true;
    return other is ActivityPageResponse &&
        activities == other.activities &&
        nextCursor == other.nextCursor &&
        members == other.members &&
        categories == other.categories;
  }

  @override
  int get hashCode {
    var _$hash = 0;
    _$hash = $jc(_$hash, activities.hashCode);
    _$hash = $jc(_$hash, nextCursor.hashCode);
    _$hash = $jc(_$hash, members.hashCode);
    _$hash = $jc(_$hash, categories.hashCode);
    _$hash = $jf(_$hash);
    return _$hash;
  }

  @override
  String toString() {
    return (newBuiltValueToStringHelper(r'ActivityPageResponse')
          ..add('activities', activities)
          ..add('nextCursor', nextCursor)
          ..add('members', members)
          ..add('categories', categories))
        .toString();
  }
}

class ActivityPageResponseBuilder
    implements Builder<ActivityPageResponse, ActivityPageResponseBuilder> {
  _$ActivityPageResponse? _$v;

  ListBuilder<ActivityResponse>? _activities;
  ListBuilder<ActivityResponse> get activities =>
      _$this._activities ??= ListBuilder<ActivityResponse>();
  set activities(ListBuilder<ActivityResponse>? activities) =>
      _$this._activities = activities;

  String? _nextCursor;
  String? get nextCursor => _$this._nextCursor;
  set nextCursor(String? nextCursor) => _$this._nextCursor = nextCursor;

  ListBuilder<ActivityMemberResponse>? _members;
  ListBuilder<ActivityMemberResponse> get members =>
      _$this._members ??= ListBuilder<ActivityMemberResponse>();
  set members(ListBuilder<ActivityMemberResponse>? members) =>
      _$this._members = members;

  ListBuilder<CategoryResponse>? _categories;
  ListBuilder<CategoryResponse> get categories =>
      _$this._categories ??= ListBuilder<CategoryResponse>();
  set categories(ListBuilder<CategoryResponse>? categories) =>
      _$this._categories = categories;

  ActivityPageResponseBuilder() {
    ActivityPageResponse._defaults(this);
  }

  ActivityPageResponseBuilder get _$this {
    final $v = _$v;
    if ($v != null) {
      _activities = $v.activities.toBuilder();
      _nextCursor = $v.nextCursor;
      _members = $v.members.toBuilder();
      _categories = $v.categories.toBuilder();
      _$v = null;
    }
    return this;
  }

  @override
  void replace(ActivityPageResponse other) {
    _$v = other as _$ActivityPageResponse;
  }

  @override
  void update(void Function(ActivityPageResponseBuilder)? updates) {
    if (updates != null) updates(this);
  }

  @override
  ActivityPageResponse build() => _build();

  _$ActivityPageResponse _build() {
    _$ActivityPageResponse _$result;
    try {
      _$result =
          _$v ??
          _$ActivityPageResponse._(
            activities: activities.build(),
            nextCursor: nextCursor,
            members: members.build(),
            categories: categories.build(),
          );
    } catch (_) {
      late String _$failedField;
      try {
        _$failedField = 'activities';
        activities.build();

        _$failedField = 'members';
        members.build();
        _$failedField = 'categories';
        categories.build();
      } catch (e) {
        throw BuiltValueNestedFieldError(
          r'ActivityPageResponse',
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
