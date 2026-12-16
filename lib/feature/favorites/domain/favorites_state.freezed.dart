// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'favorites_state.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$FavoritesState {

 List<FavoriteCollection> get collections; List<FavoriteEntry> get entries; List<FavoriteMembership> get memberships; Map<String, FavoriteIdentity> get identities; int get revision;
/// Create a copy of FavoritesState
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$FavoritesStateCopyWith<FavoritesState> get copyWith => _$FavoritesStateCopyWithImpl<FavoritesState>(this as FavoritesState, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as FavoritesState;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is FavoritesState&&const DeepCollectionEquality().equals(other.collections, _this.collections)&&const DeepCollectionEquality().equals(other.entries, _this.entries)&&const DeepCollectionEquality().equals(other.memberships, _this.memberships)&&const DeepCollectionEquality().equals(other.identities, _this.identities)&&(identical(other.revision, _this.revision) || other.revision == _this.revision));
}


@override
int get hashCode {
  final _this = this as FavoritesState;
  return Object.hash(runtimeType,const DeepCollectionEquality().hash(_this.collections),const DeepCollectionEquality().hash(_this.entries),const DeepCollectionEquality().hash(_this.memberships),const DeepCollectionEquality().hash(_this.identities),_this.revision);
}

@override
String toString() {
  final _this = this as FavoritesState;
  return 'FavoritesState(collections: ${_this.collections}, entries: ${_this.entries}, memberships: ${_this.memberships}, identities: ${_this.identities}, revision: ${_this.revision})';
}


}

/// @nodoc
abstract mixin class $FavoritesStateCopyWith<$Res>  {
  factory $FavoritesStateCopyWith(FavoritesState value, $Res Function(FavoritesState) _then) = _$FavoritesStateCopyWithImpl;
@useResult
$Res call({
 List<FavoriteCollection> collections, List<FavoriteEntry> entries, List<FavoriteMembership> memberships, Map<String, FavoriteIdentity> identities, int revision
});




}
/// @nodoc
class _$FavoritesStateCopyWithImpl<$Res>
    implements $FavoritesStateCopyWith<$Res> {
  _$FavoritesStateCopyWithImpl(this._self, this._then);

  final FavoritesState _self;
  final $Res Function(FavoritesState) _then;

/// Create a copy of FavoritesState
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? collections = null,Object? entries = null,Object? memberships = null,Object? identities = null,Object? revision = null,}) {
  return _then(FavoritesState(
collections: null == collections ? _self.collections : collections // ignore: cast_nullable_to_non_nullable
as List<FavoriteCollection>,entries: null == entries ? _self.entries : entries // ignore: cast_nullable_to_non_nullable
as List<FavoriteEntry>,memberships: null == memberships ? _self.memberships : memberships // ignore: cast_nullable_to_non_nullable
as List<FavoriteMembership>,identities: null == identities ? _self.identities : identities // ignore: cast_nullable_to_non_nullable
as Map<String, FavoriteIdentity>,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,
  ));
}

}


/// Adds pattern-matching-related methods to [FavoritesState].
extension FavoritesStatePatterns on FavoritesState {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _FavoritesState value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _FavoritesState() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _FavoritesState value)  $default,){
final _that = this;
switch (_that) {
case _FavoritesState():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _FavoritesState value)?  $default,){
final _that = this;
switch (_that) {
case _FavoritesState() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( List<FavoriteCollection> collections,  List<FavoriteEntry> entries,  List<FavoriteMembership> memberships,  Map<String, FavoriteIdentity> identities,  int revision)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _FavoritesState() when $default != null:
return $default(_that.collections,_that.entries,_that.memberships,_that.identities,_that.revision);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( List<FavoriteCollection> collections,  List<FavoriteEntry> entries,  List<FavoriteMembership> memberships,  Map<String, FavoriteIdentity> identities,  int revision)  $default,) {final _that = this;
switch (_that) {
case _FavoritesState():
return $default(_that.collections,_that.entries,_that.memberships,_that.identities,_that.revision);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( List<FavoriteCollection> collections,  List<FavoriteEntry> entries,  List<FavoriteMembership> memberships,  Map<String, FavoriteIdentity> identities,  int revision)?  $default,) {final _that = this;
switch (_that) {
case _FavoritesState() when $default != null:
return $default(_that.collections,_that.entries,_that.memberships,_that.identities,_that.revision);case _:
  return null;

}
}

}

/// @nodoc


class _FavoritesState extends FavoritesState {
  const _FavoritesState({ List<FavoriteCollection> collections = const <FavoriteCollection>[],  List<FavoriteEntry> entries = const <FavoriteEntry>[],  List<FavoriteMembership> memberships = const <FavoriteMembership>[],  Map<String, FavoriteIdentity> identities = const <String, FavoriteIdentity>{}, this.revision = 0}): _collections = collections,_entries = entries,_memberships = memberships,_identities = identities,super._();
  

 final  List<FavoriteCollection> _collections;
@override@JsonKey() List<FavoriteCollection> get collections {
  if (_collections is EqualUnmodifiableListView) return _collections;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_collections);
}

 final  List<FavoriteEntry> _entries;
@override@JsonKey() List<FavoriteEntry> get entries {
  if (_entries is EqualUnmodifiableListView) return _entries;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_entries);
}

 final  List<FavoriteMembership> _memberships;
@override@JsonKey() List<FavoriteMembership> get memberships {
  if (_memberships is EqualUnmodifiableListView) return _memberships;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableListView(_memberships);
}

 final  Map<String, FavoriteIdentity> _identities;
@override@JsonKey() Map<String, FavoriteIdentity> get identities {
  if (_identities is EqualUnmodifiableMapView) return _identities;
  // ignore: implicit_dynamic_type
  return EqualUnmodifiableMapView(_identities);
}

@override@JsonKey() final  int revision;

/// Create a copy of FavoritesState
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$FavoritesStateCopyWith<_FavoritesState> get copyWith => __$FavoritesStateCopyWithImpl<_FavoritesState>(this, _$identity);



@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _FavoritesState&&const DeepCollectionEquality().equals(other.collections, _collections)&&const DeepCollectionEquality().equals(other.entries, _entries)&&const DeepCollectionEquality().equals(other.memberships, _memberships)&&const DeepCollectionEquality().equals(other.identities, _identities)&&(identical(other.revision, revision) || other.revision == revision));
}


@override
int get hashCode {
    return Object.hash(runtimeType,const DeepCollectionEquality().hash(_collections),const DeepCollectionEquality().hash(_entries),const DeepCollectionEquality().hash(_memberships),const DeepCollectionEquality().hash(_identities),revision);
}

@override
String toString() {
    return 'FavoritesState(collections: $collections, entries: $entries, memberships: $memberships, identities: $identities, revision: $revision)';
}


}

/// @nodoc
abstract mixin class _$FavoritesStateCopyWith<$Res> implements $FavoritesStateCopyWith<$Res> {
  factory _$FavoritesStateCopyWith(_FavoritesState value, $Res Function(_FavoritesState) _then) = __$FavoritesStateCopyWithImpl;
@override @useResult
$Res call({
 List<FavoriteCollection> collections, List<FavoriteEntry> entries, List<FavoriteMembership> memberships, Map<String, FavoriteIdentity> identities, int revision
});




}
/// @nodoc
class __$FavoritesStateCopyWithImpl<$Res>
    implements _$FavoritesStateCopyWith<$Res> {
  __$FavoritesStateCopyWithImpl(this._self, this._then);

  final _FavoritesState _self;
  final $Res Function(_FavoritesState) _then;

/// Create a copy of FavoritesState
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? collections = null,Object? entries = null,Object? memberships = null,Object? identities = null,Object? revision = null,}) {
  return _then(_FavoritesState(
collections: null == collections ? _self._collections : collections // ignore: cast_nullable_to_non_nullable
as List<FavoriteCollection>,entries: null == entries ? _self._entries : entries // ignore: cast_nullable_to_non_nullable
as List<FavoriteEntry>,memberships: null == memberships ? _self._memberships : memberships // ignore: cast_nullable_to_non_nullable
as List<FavoriteMembership>,identities: null == identities ? _self._identities : identities // ignore: cast_nullable_to_non_nullable
as Map<String, FavoriteIdentity>,revision: null == revision ? _self.revision : revision // ignore: cast_nullable_to_non_nullable
as int,
  ));
}


}

// dart format on
