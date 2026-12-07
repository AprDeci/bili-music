// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'favorite_collection.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$FavoriteCollection {

 String get id; String get name; FavoriteCollectionSource get source; CollectionKind get kind; bool get isSystem; String? get remoteId; String? get coverUrl; int get itemCount; bool get isManagedByApp; DateTime? get lastSyncedAt; DateTime get createdAt; DateTime get updatedAt;
/// Create a copy of FavoriteCollection
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FavoriteCollectionCopyWith<FavoriteCollection> get copyWith => _$FavoriteCollectionCopyWithImpl<FavoriteCollection>(this as FavoriteCollection, _$identity);

  /// Serializes this FavoriteCollection to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as FavoriteCollection;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FavoriteCollection&&(identical(other.id, _this.id) || other.id == _this.id)&&(identical(other.name, _this.name) || other.name == _this.name)&&(identical(other.source, _this.source) || other.source == _this.source)&&(identical(other.kind, _this.kind) || other.kind == _this.kind)&&(identical(other.isSystem, _this.isSystem) || other.isSystem == _this.isSystem)&&(identical(other.remoteId, _this.remoteId) || other.remoteId == _this.remoteId)&&(identical(other.coverUrl, _this.coverUrl) || other.coverUrl == _this.coverUrl)&&(identical(other.itemCount, _this.itemCount) || other.itemCount == _this.itemCount)&&(identical(other.isManagedByApp, _this.isManagedByApp) || other.isManagedByApp == _this.isManagedByApp)&&(identical(other.lastSyncedAt, _this.lastSyncedAt) || other.lastSyncedAt == _this.lastSyncedAt)&&(identical(other.createdAt, _this.createdAt) || other.createdAt == _this.createdAt)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as FavoriteCollection;
  return Object.hash(runtimeType,_this.id,_this.name,_this.source,_this.kind,_this.isSystem,_this.remoteId,_this.coverUrl,_this.itemCount,_this.isManagedByApp,_this.lastSyncedAt,_this.createdAt,_this.updatedAt);
}

@override
String toString() {
  final _this = this as FavoriteCollection;
  return 'FavoriteCollection(id: ${_this.id}, name: ${_this.name}, source: ${_this.source}, kind: ${_this.kind}, isSystem: ${_this.isSystem}, remoteId: ${_this.remoteId}, coverUrl: ${_this.coverUrl}, itemCount: ${_this.itemCount}, isManagedByApp: ${_this.isManagedByApp}, lastSyncedAt: ${_this.lastSyncedAt}, createdAt: ${_this.createdAt}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $FavoriteCollectionCopyWith<$Res>  {
  factory $FavoriteCollectionCopyWith(FavoriteCollection value, $Res Function(FavoriteCollection) _then) = _$FavoriteCollectionCopyWithImpl;
@useResult
$Res call({
 String id, String name, FavoriteCollectionSource source, CollectionKind kind, bool isSystem, String? remoteId, String? coverUrl, int itemCount, bool isManagedByApp, DateTime? lastSyncedAt, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class _$FavoriteCollectionCopyWithImpl<$Res>
    implements $FavoriteCollectionCopyWith<$Res> {
  _$FavoriteCollectionCopyWithImpl(this._self, this._then);

  final FavoriteCollection _self;
  final $Res Function(FavoriteCollection) _then;

/// Create a copy of FavoriteCollection
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? id = null,Object? name = null,Object? source = null,Object? kind = null,Object? isSystem = null,Object? remoteId = freezed,Object? coverUrl = freezed,Object? itemCount = null,Object? isManagedByApp = null,Object? lastSyncedAt = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(FavoriteCollection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as FavoriteCollectionSource,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CollectionKind,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,remoteId: freezed == remoteId ? _self.remoteId : remoteId // ignore: cast_nullable_to_non_nullable
as String?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,itemCount: null == itemCount ? _self.itemCount : itemCount // ignore: cast_nullable_to_non_nullable
as int,isManagedByApp: null == isManagedByApp ? _self.isManagedByApp : isManagedByApp // ignore: cast_nullable_to_non_nullable
as bool,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}

}


/// Adds pattern-matching-related methods to [FavoriteCollection].
extension FavoriteCollectionPatterns on FavoriteCollection {
/// A variant of `map` that fallback to returning `orElse`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FavoriteCollection value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FavoriteCollection() when $default != null:
return $default(_that);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// Callbacks receives the raw object, upcasted.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case final Subclass2 value:
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FavoriteCollection value)  $default,){
final _that = this;
switch (_that) {
case _FavoriteCollection():
return $default(_that);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `map` that fallback to returning `null`.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case final Subclass value:
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FavoriteCollection value)?  $default,){
final _that = this;
switch (_that) {
case _FavoriteCollection() when $default != null:
return $default(_that);case _:
  return null;

}
}
/// A variant of `when` that fallback to an `orElse` callback.
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return orElse();
/// }
/// ```

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String id,  String name,  FavoriteCollectionSource source,  CollectionKind kind,  bool isSystem,  String? remoteId,  String? coverUrl,  int itemCount,  bool isManagedByApp,  DateTime? lastSyncedAt,  DateTime createdAt,  DateTime updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FavoriteCollection() when $default != null:
return $default(_that.id,_that.name,_that.source,_that.kind,_that.isSystem,_that.remoteId,_that.coverUrl,_that.itemCount,_that.isManagedByApp,_that.lastSyncedAt,_that.createdAt,_that.updatedAt);case _:
  return orElse();

}
}
/// A `switch`-like method, using callbacks.
///
/// As opposed to `map`, this offers destructuring.
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case Subclass2(:final field2):
///     return ...;
/// }
/// ```

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String id,  String name,  FavoriteCollectionSource source,  CollectionKind kind,  bool isSystem,  String? remoteId,  String? coverUrl,  int itemCount,  bool isManagedByApp,  DateTime? lastSyncedAt,  DateTime createdAt,  DateTime updatedAt)  $default,) {final _that = this;
switch (_that) {
case _FavoriteCollection():
return $default(_that.id,_that.name,_that.source,_that.kind,_that.isSystem,_that.remoteId,_that.coverUrl,_that.itemCount,_that.isManagedByApp,_that.lastSyncedAt,_that.createdAt,_that.updatedAt);case _:
  throw StateError('Unexpected subclass');

}
}
/// A variant of `when` that fallback to returning `null`
///
/// It is equivalent to doing:
/// ```dart
/// switch (sealedClass) {
///   case Subclass(:final field):
///     return ...;
///   case _:
///     return null;
/// }
/// ```

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String id,  String name,  FavoriteCollectionSource source,  CollectionKind kind,  bool isSystem,  String? remoteId,  String? coverUrl,  int itemCount,  bool isManagedByApp,  DateTime? lastSyncedAt,  DateTime createdAt,  DateTime updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _FavoriteCollection() when $default != null:
return $default(_that.id,_that.name,_that.source,_that.kind,_that.isSystem,_that.remoteId,_that.coverUrl,_that.itemCount,_that.isManagedByApp,_that.lastSyncedAt,_that.createdAt,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _FavoriteCollection extends FavoriteCollection {
  const _FavoriteCollection({required this.id, required this.name, this.source = FavoriteCollectionSource.local, this.kind = CollectionKind.music, this.isSystem = false, this.remoteId, this.coverUrl, this.itemCount = 0, this.isManagedByApp = false, this.lastSyncedAt, required this.createdAt, required this.updatedAt}): super._();
  factory _FavoriteCollection.fromJson(Map<String, dynamic> json) => _$FavoriteCollectionFromJson(json);

@override final  String id;
@override final  String name;
@override@JsonKey() final  FavoriteCollectionSource source;
@override@JsonKey() final  CollectionKind kind;
@override@JsonKey() final  bool isSystem;
@override final  String? remoteId;
@override final  String? coverUrl;
@override@JsonKey() final  int itemCount;
@override@JsonKey() final  bool isManagedByApp;
@override final  DateTime? lastSyncedAt;
@override final  DateTime createdAt;
@override final  DateTime updatedAt;

/// Create a copy of FavoriteCollection
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FavoriteCollectionCopyWith<_FavoriteCollection> get copyWith => __$FavoriteCollectionCopyWithImpl<_FavoriteCollection>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$FavoriteCollectionToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FavoriteCollection&&(identical(other.id, id) || other.id == id)&&(identical(other.name, name) || other.name == name)&&(identical(other.source, source) || other.source == source)&&(identical(other.kind, kind) || other.kind == kind)&&(identical(other.isSystem, isSystem) || other.isSystem == isSystem)&&(identical(other.remoteId, remoteId) || other.remoteId == remoteId)&&(identical(other.coverUrl, coverUrl) || other.coverUrl == coverUrl)&&(identical(other.itemCount, itemCount) || other.itemCount == itemCount)&&(identical(other.isManagedByApp, isManagedByApp) || other.isManagedByApp == isManagedByApp)&&(identical(other.lastSyncedAt, lastSyncedAt) || other.lastSyncedAt == lastSyncedAt)&&(identical(other.createdAt, createdAt) || other.createdAt == createdAt)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,id,name,source,kind,isSystem,remoteId,coverUrl,itemCount,isManagedByApp,lastSyncedAt,createdAt,updatedAt);
}

@override
String toString() {
    return 'FavoriteCollection(id: $id, name: $name, source: $source, kind: $kind, isSystem: $isSystem, remoteId: $remoteId, coverUrl: $coverUrl, itemCount: $itemCount, isManagedByApp: $isManagedByApp, lastSyncedAt: $lastSyncedAt, createdAt: $createdAt, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$FavoriteCollectionCopyWith<$Res> implements $FavoriteCollectionCopyWith<$Res> {
  factory _$FavoriteCollectionCopyWith(_FavoriteCollection value, $Res Function(_FavoriteCollection) _then) = __$FavoriteCollectionCopyWithImpl;
@override @useResult
$Res call({
 String id, String name, FavoriteCollectionSource source, CollectionKind kind, bool isSystem, String? remoteId, String? coverUrl, int itemCount, bool isManagedByApp, DateTime? lastSyncedAt, DateTime createdAt, DateTime updatedAt
});




}
/// @nodoc
class __$FavoriteCollectionCopyWithImpl<$Res>
    implements _$FavoriteCollectionCopyWith<$Res> {
  __$FavoriteCollectionCopyWithImpl(this._self, this._then);

  final _FavoriteCollection _self;
  final $Res Function(_FavoriteCollection) _then;

/// Create a copy of FavoriteCollection
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? id = null,Object? name = null,Object? source = null,Object? kind = null,Object? isSystem = null,Object? remoteId = freezed,Object? coverUrl = freezed,Object? itemCount = null,Object? isManagedByApp = null,Object? lastSyncedAt = freezed,Object? createdAt = null,Object? updatedAt = null,}) {
  return _then(_FavoriteCollection(
id: null == id ? _self.id : id // ignore: cast_nullable_to_non_nullable
as String,name: null == name ? _self.name : name // ignore: cast_nullable_to_non_nullable
as String,source: null == source ? _self.source : source // ignore: cast_nullable_to_non_nullable
as FavoriteCollectionSource,kind: null == kind ? _self.kind : kind // ignore: cast_nullable_to_non_nullable
as CollectionKind,isSystem: null == isSystem ? _self.isSystem : isSystem // ignore: cast_nullable_to_non_nullable
as bool,remoteId: freezed == remoteId ? _self.remoteId : remoteId // ignore: cast_nullable_to_non_nullable
as String?,coverUrl: freezed == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String?,itemCount: null == itemCount ? _self.itemCount : itemCount // ignore: cast_nullable_to_non_nullable
as int,isManagedByApp: null == isManagedByApp ? _self.isManagedByApp : isManagedByApp // ignore: cast_nullable_to_non_nullable
as bool,lastSyncedAt: freezed == lastSyncedAt ? _self.lastSyncedAt : lastSyncedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,createdAt: null == createdAt ? _self.createdAt : createdAt // ignore: cast_nullable_to_non_nullable
as DateTime,updatedAt: null == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime,
  ));
}


}

// dart format on
