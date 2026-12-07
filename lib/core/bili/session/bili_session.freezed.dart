// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'bili_session.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$BiliSession {


/// Create a copy of BiliSession
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$BiliSessionCopyWith<BiliSession> get copyWith => _$BiliSessionCopyWithImpl<BiliSession>(this as BiliSession, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as BiliSession;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is BiliSession&&(identical(other.sessData, _this.sessData) || other.sessData == _this.sessData)&&(identical(other.biliJct, _this.biliJct) || other.biliJct == _this.biliJct)&&(identical(other.dedeUserId, _this.dedeUserId) || other.dedeUserId == _this.dedeUserId)&&(identical(other.refreshToken, _this.refreshToken) || other.refreshToken == _this.refreshToken)&&(identical(other.cookie, _this.cookie) || other.cookie == _this.cookie)&&(identical(other.mid, _this.mid) || other.mid == _this.mid)&&(identical(other.uname, _this.uname) || other.uname == _this.uname)&&(identical(other.face, _this.face) || other.face == _this.face)&&(identical(other.imgKey, _this.imgKey) || other.imgKey == _this.imgKey)&&(identical(other.subKey, _this.subKey) || other.subKey == _this.subKey)&&(identical(other.buvid3, _this.buvid3) || other.buvid3 == _this.buvid3));
}


@override
int get hashCode {
  final _this = this as BiliSession;
  return Object.hash(runtimeType,_this.sessData,_this.biliJct,_this.dedeUserId,_this.refreshToken,_this.cookie,_this.mid,_this.uname,_this.face,_this.imgKey,_this.subKey,_this.buvid3);
}

@override
String toString() {
  final _this = this as BiliSession;
  return 'BiliSession(sessData: ${_this.sessData}, biliJct: ${_this.biliJct}, dedeUserId: ${_this.dedeUserId}, refreshToken: ${_this.refreshToken}, cookie: ${_this.cookie}, mid: ${_this.mid}, uname: ${_this.uname}, face: ${_this.face}, imgKey: ${_this.imgKey}, subKey: ${_this.subKey}, buvid3: ${_this.buvid3})';
}


}

/// @nodoc
abstract mixin class $BiliSessionCopyWith<$Res>  {
  factory $BiliSessionCopyWith(BiliSession value, $Res Function(BiliSession) _then) = _$BiliSessionCopyWithImpl;
@useResult
$Res call({
 String sessData, String biliJct, String dedeUserId, String refreshToken, String cookie, int? mid, String? uname, String? face, String? imgKey, String? subKey, String? buvid3
});




}
/// @nodoc
class _$BiliSessionCopyWithImpl<$Res>
    implements $BiliSessionCopyWith<$Res> {
  _$BiliSessionCopyWithImpl(this._self, this._then);

  final BiliSession _self;
  final $Res Function(BiliSession) _then;

/// Create a copy of BiliSession
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? sessData = null,Object? biliJct = null,Object? dedeUserId = null,Object? refreshToken = null,Object? cookie = null,Object? mid = freezed,Object? uname = freezed,Object? face = freezed,Object? imgKey = freezed,Object? subKey = freezed,Object? buvid3 = freezed,}) {
  return _then(BiliSession(
sessData: null == sessData ? _self.sessData : sessData // ignore: cast_nullable_to_non_nullable
as String,biliJct: null == biliJct ? _self.biliJct : biliJct // ignore: cast_nullable_to_non_nullable
as String,dedeUserId: null == dedeUserId ? _self.dedeUserId : dedeUserId // ignore: cast_nullable_to_non_nullable
as String,refreshToken: null == refreshToken ? _self.refreshToken : refreshToken // ignore: cast_nullable_to_non_nullable
as String,cookie: null == cookie ? _self.cookie : cookie // ignore: cast_nullable_to_non_nullable
as String,mid: freezed == mid ? _self.mid : mid // ignore: cast_nullable_to_non_nullable
as int?,uname: freezed == uname ? _self.uname : uname // ignore: cast_nullable_to_non_nullable
as String?,face: freezed == face ? _self.face : face // ignore: cast_nullable_to_non_nullable
as String?,imgKey: freezed == imgKey ? _self.imgKey : imgKey // ignore: cast_nullable_to_non_nullable
as String?,subKey: freezed == subKey ? _self.subKey : subKey // ignore: cast_nullable_to_non_nullable
as String?,buvid3: freezed == buvid3 ? _self.buvid3 : buvid3 // ignore: cast_nullable_to_non_nullable
as String?,
  ));
}

}


/// Adds pattern-matching-related methods to [BiliSession].
extension BiliSessionPatterns on BiliSession {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>({required TResult orElse(),}){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult map<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(){
final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>({required TResult orElse(),}) {final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>() {final _that = this;
switch (_that) {
case _:
  return null;

}
}

}

// dart format on
