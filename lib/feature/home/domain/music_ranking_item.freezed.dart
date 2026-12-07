// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'music_ranking_item.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;
/// @nodoc
mixin _$MusicRankingItem {


/// Create a copy of MusicRankingItem
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MusicRankingItemCopyWith<MusicRankingItem> get copyWith => _$MusicRankingItemCopyWithImpl<MusicRankingItem>(this as MusicRankingItem, _$identity);



@override
bool operator ==(Object other) {
  final _this = this as MusicRankingItem;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is MusicRankingItem&&(identical(other.aid, _this.aid) || other.aid == _this.aid)&&(identical(other.bvid, _this.bvid) || other.bvid == _this.bvid)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.coverUrl, _this.coverUrl) || other.coverUrl == _this.coverUrl)&&(identical(other.author, _this.author) || other.author == _this.author)&&(identical(other.tagText, _this.tagText) || other.tagText == _this.tagText)&&(identical(other.playCountText, _this.playCountText) || other.playCountText == _this.playCountText)&&(identical(other.durationText, _this.durationText) || other.durationText == _this.durationText));
}


@override
int get hashCode {
  final _this = this as MusicRankingItem;
  return Object.hash(runtimeType,_this.aid,_this.bvid,_this.title,_this.coverUrl,_this.author,_this.tagText,_this.playCountText,_this.durationText);
}

@override
String toString() {
  final _this = this as MusicRankingItem;
  return 'MusicRankingItem(aid: ${_this.aid}, bvid: ${_this.bvid}, title: ${_this.title}, coverUrl: ${_this.coverUrl}, author: ${_this.author}, tagText: ${_this.tagText}, playCountText: ${_this.playCountText}, durationText: ${_this.durationText})';
}


}

/// @nodoc
abstract mixin class $MusicRankingItemCopyWith<$Res>  {
  factory $MusicRankingItemCopyWith(MusicRankingItem value, $Res Function(MusicRankingItem) _then) = _$MusicRankingItemCopyWithImpl;
@useResult
$Res call({
 int aid, String bvid, String title, String coverUrl, String author, String tagText, String playCountText, String durationText
});




}
/// @nodoc
class _$MusicRankingItemCopyWithImpl<$Res>
    implements $MusicRankingItemCopyWith<$Res> {
  _$MusicRankingItemCopyWithImpl(this._self, this._then);

  final MusicRankingItem _self;
  final $Res Function(MusicRankingItem) _then;

/// Create a copy of MusicRankingItem
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? aid = null,Object? bvid = null,Object? title = null,Object? coverUrl = null,Object? author = null,Object? tagText = null,Object? playCountText = null,Object? durationText = null,}) {
  return _then(MusicRankingItem(
aid: null == aid ? _self.aid : aid // ignore: cast_nullable_to_non_nullable
as int,bvid: null == bvid ? _self.bvid : bvid // ignore: cast_nullable_to_non_nullable
as String,title: null == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String,coverUrl: null == coverUrl ? _self.coverUrl : coverUrl // ignore: cast_nullable_to_non_nullable
as String,author: null == author ? _self.author : author // ignore: cast_nullable_to_non_nullable
as String,tagText: null == tagText ? _self.tagText : tagText // ignore: cast_nullable_to_non_nullable
as String,playCountText: null == playCountText ? _self.playCountText : playCountText // ignore: cast_nullable_to_non_nullable
as String,durationText: null == durationText ? _self.durationText : durationText // ignore: cast_nullable_to_non_nullable
as String,
  ));
}

}


/// Adds pattern-matching-related methods to [MusicRankingItem].
extension MusicRankingItemPatterns on MusicRankingItem {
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
