// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'metadata.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$Metadata {

 String get stableId; String? get artist; String? get title; String? get lyrics; MetaLyrics? get metaLyrics; String? get albumArtUrl; int get lyricBaseOffsetMs; int get lyricOffsetMs; bool get lyricOffsetResolved; DateTime? get updatedAt;
/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$MetadataCopyWith<Metadata> get copyWith => _$MetadataCopyWithImpl<Metadata>(this as Metadata, _$identity);

  /// Serializes this Metadata to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as Metadata;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is Metadata&&(identical(other.stableId, _this.stableId) || other.stableId == _this.stableId)&&(identical(other.artist, _this.artist) || other.artist == _this.artist)&&(identical(other.title, _this.title) || other.title == _this.title)&&(identical(other.lyrics, _this.lyrics) || other.lyrics == _this.lyrics)&&(identical(other.metaLyrics, _this.metaLyrics) || other.metaLyrics == _this.metaLyrics)&&(identical(other.albumArtUrl, _this.albumArtUrl) || other.albumArtUrl == _this.albumArtUrl)&&(identical(other.lyricBaseOffsetMs, _this.lyricBaseOffsetMs) || other.lyricBaseOffsetMs == _this.lyricBaseOffsetMs)&&(identical(other.lyricOffsetMs, _this.lyricOffsetMs) || other.lyricOffsetMs == _this.lyricOffsetMs)&&(identical(other.lyricOffsetResolved, _this.lyricOffsetResolved) || other.lyricOffsetResolved == _this.lyricOffsetResolved)&&(identical(other.updatedAt, _this.updatedAt) || other.updatedAt == _this.updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as Metadata;
  return Object.hash(runtimeType,_this.stableId,_this.artist,_this.title,_this.lyrics,_this.metaLyrics,_this.albumArtUrl,_this.lyricBaseOffsetMs,_this.lyricOffsetMs,_this.lyricOffsetResolved,_this.updatedAt);
}

@override
String toString() {
  final _this = this as Metadata;
  return 'Metadata(stableId: ${_this.stableId}, artist: ${_this.artist}, title: ${_this.title}, lyrics: ${_this.lyrics}, metaLyrics: ${_this.metaLyrics}, albumArtUrl: ${_this.albumArtUrl}, lyricBaseOffsetMs: ${_this.lyricBaseOffsetMs}, lyricOffsetMs: ${_this.lyricOffsetMs}, lyricOffsetResolved: ${_this.lyricOffsetResolved}, updatedAt: ${_this.updatedAt})';
}


}

/// @nodoc
abstract mixin class $MetadataCopyWith<$Res>  {
  factory $MetadataCopyWith(Metadata value, $Res Function(Metadata) _then) = _$MetadataCopyWithImpl;
@useResult
$Res call({
 String stableId, String? artist, String? title, String? lyrics, MetaLyrics? metaLyrics, String? albumArtUrl, int lyricBaseOffsetMs, int lyricOffsetMs, bool lyricOffsetResolved, DateTime? updatedAt
});


$MetaLyricsCopyWith<$Res>? get metaLyrics;

}
/// @nodoc
class _$MetadataCopyWithImpl<$Res>
    implements $MetadataCopyWith<$Res> {
  _$MetadataCopyWithImpl(this._self, this._then);

  final Metadata _self;
  final $Res Function(Metadata) _then;

/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? stableId = null,Object? artist = freezed,Object? title = freezed,Object? lyrics = freezed,Object? metaLyrics = freezed,Object? albumArtUrl = freezed,Object? lyricBaseOffsetMs = null,Object? lyricOffsetMs = null,Object? lyricOffsetResolved = null,Object? updatedAt = freezed,}) {
  return _then(Metadata(
stableId: null == stableId ? _self.stableId : stableId // ignore: cast_nullable_to_non_nullable
as String,artist: freezed == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,lyrics: freezed == lyrics ? _self.lyrics : lyrics // ignore: cast_nullable_to_non_nullable
as String?,metaLyrics: freezed == metaLyrics ? _self.metaLyrics : metaLyrics // ignore: cast_nullable_to_non_nullable
as MetaLyrics?,albumArtUrl: freezed == albumArtUrl ? _self.albumArtUrl : albumArtUrl // ignore: cast_nullable_to_non_nullable
as String?,lyricBaseOffsetMs: null == lyricBaseOffsetMs ? _self.lyricBaseOffsetMs : lyricBaseOffsetMs // ignore: cast_nullable_to_non_nullable
as int,lyricOffsetMs: null == lyricOffsetMs ? _self.lyricOffsetMs : lyricOffsetMs // ignore: cast_nullable_to_non_nullable
as int,lyricOffsetResolved: null == lyricOffsetResolved ? _self.lyricOffsetResolved : lyricOffsetResolved // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}
/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MetaLyricsCopyWith<$Res>? get metaLyrics {
    if (_self.metaLyrics == null) {
    return null;
  }

  return $MetaLyricsCopyWith<$Res>(_self.metaLyrics!, (value) {
    return _then(_self.copyWith(metaLyrics: value));
  });
}
}


/// Adds pattern-matching-related methods to [Metadata].
extension MetadataPatterns on Metadata {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _Metadata value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _Metadata() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _Metadata value)  $default,){
final _that = this;
switch (_that) {
case _Metadata():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _Metadata value)?  $default,){
final _that = this;
switch (_that) {
case _Metadata() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function( String stableId,  String? artist,  String? title,  String? lyrics,  MetaLyrics? metaLyrics,  String? albumArtUrl,  int lyricBaseOffsetMs,  int lyricOffsetMs,  bool lyricOffsetResolved,  DateTime? updatedAt)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _Metadata() when $default != null:
return $default(_that.stableId,_that.artist,_that.title,_that.lyrics,_that.metaLyrics,_that.albumArtUrl,_that.lyricBaseOffsetMs,_that.lyricOffsetMs,_that.lyricOffsetResolved,_that.updatedAt);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function( String stableId,  String? artist,  String? title,  String? lyrics,  MetaLyrics? metaLyrics,  String? albumArtUrl,  int lyricBaseOffsetMs,  int lyricOffsetMs,  bool lyricOffsetResolved,  DateTime? updatedAt)  $default,) {final _that = this;
switch (_that) {
case _Metadata():
return $default(_that.stableId,_that.artist,_that.title,_that.lyrics,_that.metaLyrics,_that.albumArtUrl,_that.lyricBaseOffsetMs,_that.lyricOffsetMs,_that.lyricOffsetResolved,_that.updatedAt);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function( String stableId,  String? artist,  String? title,  String? lyrics,  MetaLyrics? metaLyrics,  String? albumArtUrl,  int lyricBaseOffsetMs,  int lyricOffsetMs,  bool lyricOffsetResolved,  DateTime? updatedAt)?  $default,) {final _that = this;
switch (_that) {
case _Metadata() when $default != null:
return $default(_that.stableId,_that.artist,_that.title,_that.lyrics,_that.metaLyrics,_that.albumArtUrl,_that.lyricBaseOffsetMs,_that.lyricOffsetMs,_that.lyricOffsetResolved,_that.updatedAt);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _Metadata extends Metadata {
  const _Metadata({required this.stableId, this.artist, this.title, this.lyrics, this.metaLyrics, this.albumArtUrl, this.lyricBaseOffsetMs = 0, this.lyricOffsetMs = 0, this.lyricOffsetResolved = false, this.updatedAt}): super._();
  factory _Metadata.fromJson(Map<String, dynamic> json) => _$MetadataFromJson(json);

@override final  String stableId;
@override final  String? artist;
@override final  String? title;
@override final  String? lyrics;
@override final  MetaLyrics? metaLyrics;
@override final  String? albumArtUrl;
@override@JsonKey() final  int lyricBaseOffsetMs;
@override@JsonKey() final  int lyricOffsetMs;
@override@JsonKey() final  bool lyricOffsetResolved;
@override final  DateTime? updatedAt;

/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$MetadataCopyWith<_Metadata> get copyWith => __$MetadataCopyWithImpl<_Metadata>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$MetadataToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _Metadata&&(identical(other.stableId, stableId) || other.stableId == stableId)&&(identical(other.artist, artist) || other.artist == artist)&&(identical(other.title, title) || other.title == title)&&(identical(other.lyrics, lyrics) || other.lyrics == lyrics)&&(identical(other.metaLyrics, metaLyrics) || other.metaLyrics == metaLyrics)&&(identical(other.albumArtUrl, albumArtUrl) || other.albumArtUrl == albumArtUrl)&&(identical(other.lyricBaseOffsetMs, lyricBaseOffsetMs) || other.lyricBaseOffsetMs == lyricBaseOffsetMs)&&(identical(other.lyricOffsetMs, lyricOffsetMs) || other.lyricOffsetMs == lyricOffsetMs)&&(identical(other.lyricOffsetResolved, lyricOffsetResolved) || other.lyricOffsetResolved == lyricOffsetResolved)&&(identical(other.updatedAt, updatedAt) || other.updatedAt == updatedAt));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hash(runtimeType,stableId,artist,title,lyrics,metaLyrics,albumArtUrl,lyricBaseOffsetMs,lyricOffsetMs,lyricOffsetResolved,updatedAt);
}

@override
String toString() {
    return 'Metadata(stableId: $stableId, artist: $artist, title: $title, lyrics: $lyrics, metaLyrics: $metaLyrics, albumArtUrl: $albumArtUrl, lyricBaseOffsetMs: $lyricBaseOffsetMs, lyricOffsetMs: $lyricOffsetMs, lyricOffsetResolved: $lyricOffsetResolved, updatedAt: $updatedAt)';
}


}

/// @nodoc
abstract mixin class _$MetadataCopyWith<$Res> implements $MetadataCopyWith<$Res> {
  factory _$MetadataCopyWith(_Metadata value, $Res Function(_Metadata) _then) = __$MetadataCopyWithImpl;
@override @useResult
$Res call({
 String stableId, String? artist, String? title, String? lyrics, MetaLyrics? metaLyrics, String? albumArtUrl, int lyricBaseOffsetMs, int lyricOffsetMs, bool lyricOffsetResolved, DateTime? updatedAt
});


@override $MetaLyricsCopyWith<$Res>? get metaLyrics;

}
/// @nodoc
class __$MetadataCopyWithImpl<$Res>
    implements _$MetadataCopyWith<$Res> {
  __$MetadataCopyWithImpl(this._self, this._then);

  final _Metadata _self;
  final $Res Function(_Metadata) _then;

/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? stableId = null,Object? artist = freezed,Object? title = freezed,Object? lyrics = freezed,Object? metaLyrics = freezed,Object? albumArtUrl = freezed,Object? lyricBaseOffsetMs = null,Object? lyricOffsetMs = null,Object? lyricOffsetResolved = null,Object? updatedAt = freezed,}) {
  return _then(_Metadata(
stableId: null == stableId ? _self.stableId : stableId // ignore: cast_nullable_to_non_nullable
as String,artist: freezed == artist ? _self.artist : artist // ignore: cast_nullable_to_non_nullable
as String?,title: freezed == title ? _self.title : title // ignore: cast_nullable_to_non_nullable
as String?,lyrics: freezed == lyrics ? _self.lyrics : lyrics // ignore: cast_nullable_to_non_nullable
as String?,metaLyrics: freezed == metaLyrics ? _self.metaLyrics : metaLyrics // ignore: cast_nullable_to_non_nullable
as MetaLyrics?,albumArtUrl: freezed == albumArtUrl ? _self.albumArtUrl : albumArtUrl // ignore: cast_nullable_to_non_nullable
as String?,lyricBaseOffsetMs: null == lyricBaseOffsetMs ? _self.lyricBaseOffsetMs : lyricBaseOffsetMs // ignore: cast_nullable_to_non_nullable
as int,lyricOffsetMs: null == lyricOffsetMs ? _self.lyricOffsetMs : lyricOffsetMs // ignore: cast_nullable_to_non_nullable
as int,lyricOffsetResolved: null == lyricOffsetResolved ? _self.lyricOffsetResolved : lyricOffsetResolved // ignore: cast_nullable_to_non_nullable
as bool,updatedAt: freezed == updatedAt ? _self.updatedAt : updatedAt // ignore: cast_nullable_to_non_nullable
as DateTime?,
  ));
}

/// Create a copy of Metadata
/// with the given fields replaced by the non-null parameter values.
@override
@pragma('vm:prefer-inline')
$MetaLyricsCopyWith<$Res>? get metaLyrics {
    if (_self.metaLyrics == null) {
    return null;
  }

  return $MetaLyricsCopyWith<$Res>(_self.metaLyrics!, (value) {
    return _then(_self.copyWith(metaLyrics: value));
  });
}
}

// dart format on
