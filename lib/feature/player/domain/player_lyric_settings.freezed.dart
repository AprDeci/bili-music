// GENERATED CODE - DO NOT MODIFY BY HAND
// coverage:ignore-file
// ignore_for_file: type=lint, type=warning, deprecated_member_use, deprecated_member_use_from_same_package
// ignore_for_file: unused_element, deprecated_member_use, deprecated_member_use_from_same_package, use_function_type_syntax_for_parameters, unnecessary_const, avoid_init_to_null, invalid_override_different_default_values_named, prefer_expression_function_bodies, annotate_overrides, invalid_annotation_target, unnecessary_question_mark

part of 'player_lyric_settings.dart';

// **************************************************************************
// FreezedGenerator
// **************************************************************************

// GENERATED CODE - DO NOT MODIFY BY HAND
// dart format off
T _$identity<T>(T value) => value;

/// @nodoc
mixin _$PlayerLyricSettings {

@JsonKey(fromJson: _fontScaleFromJson) double get fontScale;@JsonKey(fromJson: _activeFontSizeFromJson) double? get activeFontSize;@JsonKey(fromJson: _activeFontWeightFromJson) int get activeFontWeight;@JsonKey(fromJson: _textOpacityFromJson) double get textOpacity;@JsonKey(fromJson: _activeTextOpacityFromJson) double? get activeTextOpacity;@JsonKey(fromJson: _nullableColorFromJson) int? get activeTextColor;@JsonKey(fromJson: _translationFontSizeFromJson) double? get translationFontSize;@JsonKey(fromJson: _activeTranslationFontSizeFromJson) double? get activeTranslationFontSize;@JsonKey(fromJson: _translationSpacingFromJson) double get translationSpacing;@JsonKey(fromJson: _lineSpacingFromJson) double get lineSpacing;@JsonKey(unknownEnumValue: PlayerLyricAlignment.start) PlayerLyricAlignment get alignment;@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PlayerLyricAlignment? get contentAlignment;@JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable) PlayerLyricDisplayMode get displayMode;@JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed) PlayerLyricLayoutMode get layoutMode;@JsonKey(fromJson: _horizontalPaddingFromJson) double get horizontalPadding;@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit get activeAnchorUnit;@JsonKey(fromJson: _anchorPositionFromJson) double get activeAnchorPosition;@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget get activeAnchorTarget;@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit get selectionAnchorUnit;@JsonKey(fromJson: _anchorPositionFromJson) double get selectionAnchorPosition;@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget get selectionAnchorTarget;@JsonKey(fromJson: _showTranslationFromJson) bool get showTranslation;@JsonKey(unknownEnumValue: PlayerLyricColorMode.cover) PlayerLyricColorMode get colorMode;@JsonKey(fromJson: _customColorFromJson) int get customColor;@JsonKey(unknownEnumValue: PlayerLyricMotion.full) PlayerLyricMotion get motion;
/// Create a copy of PlayerLyricSettings
/// with the given fields replaced by the non-null parameter values.
@JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
$PlayerLyricSettingsCopyWith<PlayerLyricSettings> get copyWith => _$PlayerLyricSettingsCopyWithImpl<PlayerLyricSettings>(this as PlayerLyricSettings, _$identity);

  /// Serializes this PlayerLyricSettings to a JSON map.
  Map<String, dynamic> toJson();


@override
bool operator ==(Object other) {
  final _this = this as PlayerLyricSettings;
  return identical(this, other) || (other.runtimeType == runtimeType&&other is PlayerLyricSettings&&(identical(other.fontScale, _this.fontScale) || other.fontScale == _this.fontScale)&&(identical(other.activeFontSize, _this.activeFontSize) || other.activeFontSize == _this.activeFontSize)&&(identical(other.activeFontWeight, _this.activeFontWeight) || other.activeFontWeight == _this.activeFontWeight)&&(identical(other.textOpacity, _this.textOpacity) || other.textOpacity == _this.textOpacity)&&(identical(other.activeTextOpacity, _this.activeTextOpacity) || other.activeTextOpacity == _this.activeTextOpacity)&&(identical(other.activeTextColor, _this.activeTextColor) || other.activeTextColor == _this.activeTextColor)&&(identical(other.translationFontSize, _this.translationFontSize) || other.translationFontSize == _this.translationFontSize)&&(identical(other.activeTranslationFontSize, _this.activeTranslationFontSize) || other.activeTranslationFontSize == _this.activeTranslationFontSize)&&(identical(other.translationSpacing, _this.translationSpacing) || other.translationSpacing == _this.translationSpacing)&&(identical(other.lineSpacing, _this.lineSpacing) || other.lineSpacing == _this.lineSpacing)&&(identical(other.alignment, _this.alignment) || other.alignment == _this.alignment)&&(identical(other.contentAlignment, _this.contentAlignment) || other.contentAlignment == _this.contentAlignment)&&(identical(other.displayMode, _this.displayMode) || other.displayMode == _this.displayMode)&&(identical(other.layoutMode, _this.layoutMode) || other.layoutMode == _this.layoutMode)&&(identical(other.horizontalPadding, _this.horizontalPadding) || other.horizontalPadding == _this.horizontalPadding)&&(identical(other.activeAnchorUnit, _this.activeAnchorUnit) || other.activeAnchorUnit == _this.activeAnchorUnit)&&(identical(other.activeAnchorPosition, _this.activeAnchorPosition) || other.activeAnchorPosition == _this.activeAnchorPosition)&&(identical(other.activeAnchorTarget, _this.activeAnchorTarget) || other.activeAnchorTarget == _this.activeAnchorTarget)&&(identical(other.selectionAnchorUnit, _this.selectionAnchorUnit) || other.selectionAnchorUnit == _this.selectionAnchorUnit)&&(identical(other.selectionAnchorPosition, _this.selectionAnchorPosition) || other.selectionAnchorPosition == _this.selectionAnchorPosition)&&(identical(other.selectionAnchorTarget, _this.selectionAnchorTarget) || other.selectionAnchorTarget == _this.selectionAnchorTarget)&&(identical(other.showTranslation, _this.showTranslation) || other.showTranslation == _this.showTranslation)&&(identical(other.colorMode, _this.colorMode) || other.colorMode == _this.colorMode)&&(identical(other.customColor, _this.customColor) || other.customColor == _this.customColor)&&(identical(other.motion, _this.motion) || other.motion == _this.motion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
  final _this = this as PlayerLyricSettings;
  return Object.hashAll([runtimeType,_this.fontScale,_this.activeFontSize,_this.activeFontWeight,_this.textOpacity,_this.activeTextOpacity,_this.activeTextColor,_this.translationFontSize,_this.activeTranslationFontSize,_this.translationSpacing,_this.lineSpacing,_this.alignment,_this.contentAlignment,_this.displayMode,_this.layoutMode,_this.horizontalPadding,_this.activeAnchorUnit,_this.activeAnchorPosition,_this.activeAnchorTarget,_this.selectionAnchorUnit,_this.selectionAnchorPosition,_this.selectionAnchorTarget,_this.showTranslation,_this.colorMode,_this.customColor,_this.motion]);
}

@override
String toString() {
  final _this = this as PlayerLyricSettings;
  return 'PlayerLyricSettings(fontScale: ${_this.fontScale}, activeFontSize: ${_this.activeFontSize}, activeFontWeight: ${_this.activeFontWeight}, textOpacity: ${_this.textOpacity}, activeTextOpacity: ${_this.activeTextOpacity}, activeTextColor: ${_this.activeTextColor}, translationFontSize: ${_this.translationFontSize}, activeTranslationFontSize: ${_this.activeTranslationFontSize}, translationSpacing: ${_this.translationSpacing}, lineSpacing: ${_this.lineSpacing}, alignment: ${_this.alignment}, contentAlignment: ${_this.contentAlignment}, displayMode: ${_this.displayMode}, layoutMode: ${_this.layoutMode}, horizontalPadding: ${_this.horizontalPadding}, activeAnchorUnit: ${_this.activeAnchorUnit}, activeAnchorPosition: ${_this.activeAnchorPosition}, activeAnchorTarget: ${_this.activeAnchorTarget}, selectionAnchorUnit: ${_this.selectionAnchorUnit}, selectionAnchorPosition: ${_this.selectionAnchorPosition}, selectionAnchorTarget: ${_this.selectionAnchorTarget}, showTranslation: ${_this.showTranslation}, colorMode: ${_this.colorMode}, customColor: ${_this.customColor}, motion: ${_this.motion})';
}


}

/// @nodoc
abstract mixin class $PlayerLyricSettingsCopyWith<$Res>  {
  factory $PlayerLyricSettingsCopyWith(PlayerLyricSettings value, $Res Function(PlayerLyricSettings) _then) = _$PlayerLyricSettingsCopyWithImpl;
@useResult
$Res call({
@JsonKey(fromJson: _fontScaleFromJson) double fontScale,@JsonKey(fromJson: _activeFontSizeFromJson) double? activeFontSize,@JsonKey(fromJson: _activeFontWeightFromJson) int activeFontWeight,@JsonKey(fromJson: _textOpacityFromJson) double textOpacity,@JsonKey(fromJson: _activeTextOpacityFromJson) double? activeTextOpacity,@JsonKey(fromJson: _nullableColorFromJson) int? activeTextColor,@JsonKey(fromJson: _translationFontSizeFromJson) double? translationFontSize,@JsonKey(fromJson: _activeTranslationFontSizeFromJson) double? activeTranslationFontSize,@JsonKey(fromJson: _translationSpacingFromJson) double translationSpacing,@JsonKey(fromJson: _lineSpacingFromJson) double lineSpacing,@JsonKey(unknownEnumValue: PlayerLyricAlignment.start) PlayerLyricAlignment alignment,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PlayerLyricAlignment? contentAlignment,@JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable) PlayerLyricDisplayMode displayMode,@JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed) PlayerLyricLayoutMode layoutMode,@JsonKey(fromJson: _horizontalPaddingFromJson) double horizontalPadding,@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit activeAnchorUnit,@JsonKey(fromJson: _anchorPositionFromJson) double activeAnchorPosition,@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget activeAnchorTarget,@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit selectionAnchorUnit,@JsonKey(fromJson: _anchorPositionFromJson) double selectionAnchorPosition,@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget selectionAnchorTarget,@JsonKey(fromJson: _showTranslationFromJson) bool showTranslation,@JsonKey(unknownEnumValue: PlayerLyricColorMode.cover) PlayerLyricColorMode colorMode,@JsonKey(fromJson: _customColorFromJson) int customColor,@JsonKey(unknownEnumValue: PlayerLyricMotion.full) PlayerLyricMotion motion
});




}
/// @nodoc
class _$PlayerLyricSettingsCopyWithImpl<$Res>
    implements $PlayerLyricSettingsCopyWith<$Res> {
  _$PlayerLyricSettingsCopyWithImpl(this._self, this._then);

  final PlayerLyricSettings _self;
  final $Res Function(PlayerLyricSettings) _then;

/// Create a copy of PlayerLyricSettings
/// with the given fields replaced by the non-null parameter values.
@pragma('vm:prefer-inline') @override $Res call({Object? fontScale = null,Object? activeFontSize = freezed,Object? activeFontWeight = null,Object? textOpacity = null,Object? activeTextOpacity = freezed,Object? activeTextColor = freezed,Object? translationFontSize = freezed,Object? activeTranslationFontSize = freezed,Object? translationSpacing = null,Object? lineSpacing = null,Object? alignment = null,Object? contentAlignment = freezed,Object? displayMode = null,Object? layoutMode = null,Object? horizontalPadding = null,Object? activeAnchorUnit = null,Object? activeAnchorPosition = null,Object? activeAnchorTarget = null,Object? selectionAnchorUnit = null,Object? selectionAnchorPosition = null,Object? selectionAnchorTarget = null,Object? showTranslation = null,Object? colorMode = null,Object? customColor = null,Object? motion = null,}) {
  return _then(PlayerLyricSettings(
fontScale: null == fontScale ? _self.fontScale : fontScale // ignore: cast_nullable_to_non_nullable
as double,activeFontSize: freezed == activeFontSize ? _self.activeFontSize : activeFontSize // ignore: cast_nullable_to_non_nullable
as double?,activeFontWeight: null == activeFontWeight ? _self.activeFontWeight : activeFontWeight // ignore: cast_nullable_to_non_nullable
as int,textOpacity: null == textOpacity ? _self.textOpacity : textOpacity // ignore: cast_nullable_to_non_nullable
as double,activeTextOpacity: freezed == activeTextOpacity ? _self.activeTextOpacity : activeTextOpacity // ignore: cast_nullable_to_non_nullable
as double?,activeTextColor: freezed == activeTextColor ? _self.activeTextColor : activeTextColor // ignore: cast_nullable_to_non_nullable
as int?,translationFontSize: freezed == translationFontSize ? _self.translationFontSize : translationFontSize // ignore: cast_nullable_to_non_nullable
as double?,activeTranslationFontSize: freezed == activeTranslationFontSize ? _self.activeTranslationFontSize : activeTranslationFontSize // ignore: cast_nullable_to_non_nullable
as double?,translationSpacing: null == translationSpacing ? _self.translationSpacing : translationSpacing // ignore: cast_nullable_to_non_nullable
as double,lineSpacing: null == lineSpacing ? _self.lineSpacing : lineSpacing // ignore: cast_nullable_to_non_nullable
as double,alignment: null == alignment ? _self.alignment : alignment // ignore: cast_nullable_to_non_nullable
as PlayerLyricAlignment,contentAlignment: freezed == contentAlignment ? _self.contentAlignment : contentAlignment // ignore: cast_nullable_to_non_nullable
as PlayerLyricAlignment?,displayMode: null == displayMode ? _self.displayMode : displayMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricDisplayMode,layoutMode: null == layoutMode ? _self.layoutMode : layoutMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricLayoutMode,horizontalPadding: null == horizontalPadding ? _self.horizontalPadding : horizontalPadding // ignore: cast_nullable_to_non_nullable
as double,activeAnchorUnit: null == activeAnchorUnit ? _self.activeAnchorUnit : activeAnchorUnit // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorUnit,activeAnchorPosition: null == activeAnchorPosition ? _self.activeAnchorPosition : activeAnchorPosition // ignore: cast_nullable_to_non_nullable
as double,activeAnchorTarget: null == activeAnchorTarget ? _self.activeAnchorTarget : activeAnchorTarget // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorTarget,selectionAnchorUnit: null == selectionAnchorUnit ? _self.selectionAnchorUnit : selectionAnchorUnit // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorUnit,selectionAnchorPosition: null == selectionAnchorPosition ? _self.selectionAnchorPosition : selectionAnchorPosition // ignore: cast_nullable_to_non_nullable
as double,selectionAnchorTarget: null == selectionAnchorTarget ? _self.selectionAnchorTarget : selectionAnchorTarget // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorTarget,showTranslation: null == showTranslation ? _self.showTranslation : showTranslation // ignore: cast_nullable_to_non_nullable
as bool,colorMode: null == colorMode ? _self.colorMode : colorMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricColorMode,customColor: null == customColor ? _self.customColor : customColor // ignore: cast_nullable_to_non_nullable
as int,motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as PlayerLyricMotion,
  ));
}

}


/// Adds pattern-matching-related methods to [PlayerLyricSettings].
extension PlayerLyricSettingsPatterns on PlayerLyricSettings {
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

@optionalTypeArgs TResult maybeMap<TResult extends Object?>(TResult Function( _PlayerLyricSettings value)?  $default,{required TResult orElse(),}){
final _that = this;
switch (_that) {
case _PlayerLyricSettings() when $default != null:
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

@optionalTypeArgs TResult map<TResult extends Object?>(TResult Function( _PlayerLyricSettings value)  $default,){
final _that = this;
switch (_that) {
case _PlayerLyricSettings():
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

@optionalTypeArgs TResult? mapOrNull<TResult extends Object?>(TResult? Function( _PlayerLyricSettings value)?  $default,){
final _that = this;
switch (_that) {
case _PlayerLyricSettings() when $default != null:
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

@optionalTypeArgs TResult maybeWhen<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _fontScaleFromJson)  double fontScale, @JsonKey(fromJson: _activeFontSizeFromJson)  double? activeFontSize, @JsonKey(fromJson: _activeFontWeightFromJson)  int activeFontWeight, @JsonKey(fromJson: _textOpacityFromJson)  double textOpacity, @JsonKey(fromJson: _activeTextOpacityFromJson)  double? activeTextOpacity, @JsonKey(fromJson: _nullableColorFromJson)  int? activeTextColor, @JsonKey(fromJson: _translationFontSizeFromJson)  double? translationFontSize, @JsonKey(fromJson: _activeTranslationFontSizeFromJson)  double? activeTranslationFontSize, @JsonKey(fromJson: _translationSpacingFromJson)  double translationSpacing, @JsonKey(fromJson: _lineSpacingFromJson)  double lineSpacing, @JsonKey(unknownEnumValue: PlayerLyricAlignment.start)  PlayerLyricAlignment alignment, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PlayerLyricAlignment? contentAlignment, @JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable)  PlayerLyricDisplayMode displayMode, @JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed)  PlayerLyricLayoutMode layoutMode, @JsonKey(fromJson: _horizontalPaddingFromJson)  double horizontalPadding, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit activeAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double activeAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget activeAnchorTarget, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit selectionAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double selectionAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget selectionAnchorTarget, @JsonKey(fromJson: _showTranslationFromJson)  bool showTranslation, @JsonKey(unknownEnumValue: PlayerLyricColorMode.cover)  PlayerLyricColorMode colorMode, @JsonKey(fromJson: _customColorFromJson)  int customColor, @JsonKey(unknownEnumValue: PlayerLyricMotion.full)  PlayerLyricMotion motion)?  $default,{required TResult orElse(),}) {final _that = this;
switch (_that) {
case _PlayerLyricSettings() when $default != null:
return $default(_that.fontScale,_that.activeFontSize,_that.activeFontWeight,_that.textOpacity,_that.activeTextOpacity,_that.activeTextColor,_that.translationFontSize,_that.activeTranslationFontSize,_that.translationSpacing,_that.lineSpacing,_that.alignment,_that.contentAlignment,_that.displayMode,_that.layoutMode,_that.horizontalPadding,_that.activeAnchorUnit,_that.activeAnchorPosition,_that.activeAnchorTarget,_that.selectionAnchorUnit,_that.selectionAnchorPosition,_that.selectionAnchorTarget,_that.showTranslation,_that.colorMode,_that.customColor,_that.motion);case _:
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

@optionalTypeArgs TResult when<TResult extends Object?>(TResult Function(@JsonKey(fromJson: _fontScaleFromJson)  double fontScale, @JsonKey(fromJson: _activeFontSizeFromJson)  double? activeFontSize, @JsonKey(fromJson: _activeFontWeightFromJson)  int activeFontWeight, @JsonKey(fromJson: _textOpacityFromJson)  double textOpacity, @JsonKey(fromJson: _activeTextOpacityFromJson)  double? activeTextOpacity, @JsonKey(fromJson: _nullableColorFromJson)  int? activeTextColor, @JsonKey(fromJson: _translationFontSizeFromJson)  double? translationFontSize, @JsonKey(fromJson: _activeTranslationFontSizeFromJson)  double? activeTranslationFontSize, @JsonKey(fromJson: _translationSpacingFromJson)  double translationSpacing, @JsonKey(fromJson: _lineSpacingFromJson)  double lineSpacing, @JsonKey(unknownEnumValue: PlayerLyricAlignment.start)  PlayerLyricAlignment alignment, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PlayerLyricAlignment? contentAlignment, @JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable)  PlayerLyricDisplayMode displayMode, @JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed)  PlayerLyricLayoutMode layoutMode, @JsonKey(fromJson: _horizontalPaddingFromJson)  double horizontalPadding, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit activeAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double activeAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget activeAnchorTarget, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit selectionAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double selectionAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget selectionAnchorTarget, @JsonKey(fromJson: _showTranslationFromJson)  bool showTranslation, @JsonKey(unknownEnumValue: PlayerLyricColorMode.cover)  PlayerLyricColorMode colorMode, @JsonKey(fromJson: _customColorFromJson)  int customColor, @JsonKey(unknownEnumValue: PlayerLyricMotion.full)  PlayerLyricMotion motion)  $default,) {final _that = this;
switch (_that) {
case _PlayerLyricSettings():
return $default(_that.fontScale,_that.activeFontSize,_that.activeFontWeight,_that.textOpacity,_that.activeTextOpacity,_that.activeTextColor,_that.translationFontSize,_that.activeTranslationFontSize,_that.translationSpacing,_that.lineSpacing,_that.alignment,_that.contentAlignment,_that.displayMode,_that.layoutMode,_that.horizontalPadding,_that.activeAnchorUnit,_that.activeAnchorPosition,_that.activeAnchorTarget,_that.selectionAnchorUnit,_that.selectionAnchorPosition,_that.selectionAnchorTarget,_that.showTranslation,_that.colorMode,_that.customColor,_that.motion);case _:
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

@optionalTypeArgs TResult? whenOrNull<TResult extends Object?>(TResult? Function(@JsonKey(fromJson: _fontScaleFromJson)  double fontScale, @JsonKey(fromJson: _activeFontSizeFromJson)  double? activeFontSize, @JsonKey(fromJson: _activeFontWeightFromJson)  int activeFontWeight, @JsonKey(fromJson: _textOpacityFromJson)  double textOpacity, @JsonKey(fromJson: _activeTextOpacityFromJson)  double? activeTextOpacity, @JsonKey(fromJson: _nullableColorFromJson)  int? activeTextColor, @JsonKey(fromJson: _translationFontSizeFromJson)  double? translationFontSize, @JsonKey(fromJson: _activeTranslationFontSizeFromJson)  double? activeTranslationFontSize, @JsonKey(fromJson: _translationSpacingFromJson)  double translationSpacing, @JsonKey(fromJson: _lineSpacingFromJson)  double lineSpacing, @JsonKey(unknownEnumValue: PlayerLyricAlignment.start)  PlayerLyricAlignment alignment, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue)  PlayerLyricAlignment? contentAlignment, @JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable)  PlayerLyricDisplayMode displayMode, @JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed)  PlayerLyricLayoutMode layoutMode, @JsonKey(fromJson: _horizontalPaddingFromJson)  double horizontalPadding, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit activeAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double activeAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget activeAnchorTarget, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction)  PlayerLyricAnchorUnit selectionAnchorUnit, @JsonKey(fromJson: _anchorPositionFromJson)  double selectionAnchorPosition, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText)  PlayerLyricAnchorTarget selectionAnchorTarget, @JsonKey(fromJson: _showTranslationFromJson)  bool showTranslation, @JsonKey(unknownEnumValue: PlayerLyricColorMode.cover)  PlayerLyricColorMode colorMode, @JsonKey(fromJson: _customColorFromJson)  int customColor, @JsonKey(unknownEnumValue: PlayerLyricMotion.full)  PlayerLyricMotion motion)?  $default,) {final _that = this;
switch (_that) {
case _PlayerLyricSettings() when $default != null:
return $default(_that.fontScale,_that.activeFontSize,_that.activeFontWeight,_that.textOpacity,_that.activeTextOpacity,_that.activeTextColor,_that.translationFontSize,_that.activeTranslationFontSize,_that.translationSpacing,_that.lineSpacing,_that.alignment,_that.contentAlignment,_that.displayMode,_that.layoutMode,_that.horizontalPadding,_that.activeAnchorUnit,_that.activeAnchorPosition,_that.activeAnchorTarget,_that.selectionAnchorUnit,_that.selectionAnchorPosition,_that.selectionAnchorTarget,_that.showTranslation,_that.colorMode,_that.customColor,_that.motion);case _:
  return null;

}
}

}

/// @nodoc
@JsonSerializable()

class _PlayerLyricSettings extends PlayerLyricSettings {
  const _PlayerLyricSettings({@JsonKey(fromJson: _fontScaleFromJson) this.fontScale = 1.0, @JsonKey(fromJson: _activeFontSizeFromJson) this.activeFontSize, @JsonKey(fromJson: _activeFontWeightFromJson) this.activeFontWeight = 700, @JsonKey(fromJson: _textOpacityFromJson) this.textOpacity = 0.6, @JsonKey(fromJson: _activeTextOpacityFromJson) this.activeTextOpacity, @JsonKey(fromJson: _nullableColorFromJson) this.activeTextColor, @JsonKey(fromJson: _translationFontSizeFromJson) this.translationFontSize, @JsonKey(fromJson: _activeTranslationFontSizeFromJson) this.activeTranslationFontSize, @JsonKey(fromJson: _translationSpacingFromJson) this.translationSpacing = 8.0, @JsonKey(fromJson: _lineSpacingFromJson) this.lineSpacing = 24.0, @JsonKey(unknownEnumValue: PlayerLyricAlignment.start) this.alignment = PlayerLyricAlignment.start, @JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) this.contentAlignment, @JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable) this.displayMode = PlayerLyricDisplayMode.scrollable, @JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed) this.layoutMode = PlayerLyricLayoutMode.fixed, @JsonKey(fromJson: _horizontalPaddingFromJson) this.horizontalPadding = 24.0, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) this.activeAnchorUnit = PlayerLyricAnchorUnit.fraction, @JsonKey(fromJson: _anchorPositionFromJson) this.activeAnchorPosition = 0.38, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) this.activeAnchorTarget = PlayerLyricAnchorTarget.mainText, @JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) this.selectionAnchorUnit = PlayerLyricAnchorUnit.fraction, @JsonKey(fromJson: _anchorPositionFromJson) this.selectionAnchorPosition = 0.38, @JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) this.selectionAnchorTarget = PlayerLyricAnchorTarget.mainText, @JsonKey(fromJson: _showTranslationFromJson) this.showTranslation = true, @JsonKey(unknownEnumValue: PlayerLyricColorMode.cover) this.colorMode = PlayerLyricColorMode.cover, @JsonKey(fromJson: _customColorFromJson) this.customColor = 0xffe91e63, @JsonKey(unknownEnumValue: PlayerLyricMotion.full) this.motion = PlayerLyricMotion.full}): super._();
  factory _PlayerLyricSettings.fromJson(Map<String, dynamic> json) => _$PlayerLyricSettingsFromJson(json);

@override@JsonKey(fromJson: _fontScaleFromJson) final  double fontScale;
@override@JsonKey(fromJson: _activeFontSizeFromJson) final  double? activeFontSize;
@override@JsonKey(fromJson: _activeFontWeightFromJson) final  int activeFontWeight;
@override@JsonKey(fromJson: _textOpacityFromJson) final  double textOpacity;
@override@JsonKey(fromJson: _activeTextOpacityFromJson) final  double? activeTextOpacity;
@override@JsonKey(fromJson: _nullableColorFromJson) final  int? activeTextColor;
@override@JsonKey(fromJson: _translationFontSizeFromJson) final  double? translationFontSize;
@override@JsonKey(fromJson: _activeTranslationFontSizeFromJson) final  double? activeTranslationFontSize;
@override@JsonKey(fromJson: _translationSpacingFromJson) final  double translationSpacing;
@override@JsonKey(fromJson: _lineSpacingFromJson) final  double lineSpacing;
@override@JsonKey(unknownEnumValue: PlayerLyricAlignment.start) final  PlayerLyricAlignment alignment;
@override@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) final  PlayerLyricAlignment? contentAlignment;
@override@JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable) final  PlayerLyricDisplayMode displayMode;
@override@JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed) final  PlayerLyricLayoutMode layoutMode;
@override@JsonKey(fromJson: _horizontalPaddingFromJson) final  double horizontalPadding;
@override@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) final  PlayerLyricAnchorUnit activeAnchorUnit;
@override@JsonKey(fromJson: _anchorPositionFromJson) final  double activeAnchorPosition;
@override@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) final  PlayerLyricAnchorTarget activeAnchorTarget;
@override@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) final  PlayerLyricAnchorUnit selectionAnchorUnit;
@override@JsonKey(fromJson: _anchorPositionFromJson) final  double selectionAnchorPosition;
@override@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) final  PlayerLyricAnchorTarget selectionAnchorTarget;
@override@JsonKey(fromJson: _showTranslationFromJson) final  bool showTranslation;
@override@JsonKey(unknownEnumValue: PlayerLyricColorMode.cover) final  PlayerLyricColorMode colorMode;
@override@JsonKey(fromJson: _customColorFromJson) final  int customColor;
@override@JsonKey(unknownEnumValue: PlayerLyricMotion.full) final  PlayerLyricMotion motion;

/// Create a copy of PlayerLyricSettings
/// with the given fields replaced by the non-null parameter values.
@override @JsonKey(includeFromJson: false, includeToJson: false)
@pragma('vm:prefer-inline')
_$PlayerLyricSettingsCopyWith<_PlayerLyricSettings> get copyWith => __$PlayerLyricSettingsCopyWithImpl<_PlayerLyricSettings>(this, _$identity);

@override
Map<String, dynamic> toJson() {
  return _$PlayerLyricSettingsToJson(this, );
}

@override
bool operator ==(Object other) {
    return identical(this, other) || (other.runtimeType == runtimeType&&other is _PlayerLyricSettings&&(identical(other.fontScale, fontScale) || other.fontScale == fontScale)&&(identical(other.activeFontSize, activeFontSize) || other.activeFontSize == activeFontSize)&&(identical(other.activeFontWeight, activeFontWeight) || other.activeFontWeight == activeFontWeight)&&(identical(other.textOpacity, textOpacity) || other.textOpacity == textOpacity)&&(identical(other.activeTextOpacity, activeTextOpacity) || other.activeTextOpacity == activeTextOpacity)&&(identical(other.activeTextColor, activeTextColor) || other.activeTextColor == activeTextColor)&&(identical(other.translationFontSize, translationFontSize) || other.translationFontSize == translationFontSize)&&(identical(other.activeTranslationFontSize, activeTranslationFontSize) || other.activeTranslationFontSize == activeTranslationFontSize)&&(identical(other.translationSpacing, translationSpacing) || other.translationSpacing == translationSpacing)&&(identical(other.lineSpacing, lineSpacing) || other.lineSpacing == lineSpacing)&&(identical(other.alignment, alignment) || other.alignment == alignment)&&(identical(other.contentAlignment, contentAlignment) || other.contentAlignment == contentAlignment)&&(identical(other.displayMode, displayMode) || other.displayMode == displayMode)&&(identical(other.layoutMode, layoutMode) || other.layoutMode == layoutMode)&&(identical(other.horizontalPadding, horizontalPadding) || other.horizontalPadding == horizontalPadding)&&(identical(other.activeAnchorUnit, activeAnchorUnit) || other.activeAnchorUnit == activeAnchorUnit)&&(identical(other.activeAnchorPosition, activeAnchorPosition) || other.activeAnchorPosition == activeAnchorPosition)&&(identical(other.activeAnchorTarget, activeAnchorTarget) || other.activeAnchorTarget == activeAnchorTarget)&&(identical(other.selectionAnchorUnit, selectionAnchorUnit) || other.selectionAnchorUnit == selectionAnchorUnit)&&(identical(other.selectionAnchorPosition, selectionAnchorPosition) || other.selectionAnchorPosition == selectionAnchorPosition)&&(identical(other.selectionAnchorTarget, selectionAnchorTarget) || other.selectionAnchorTarget == selectionAnchorTarget)&&(identical(other.showTranslation, showTranslation) || other.showTranslation == showTranslation)&&(identical(other.colorMode, colorMode) || other.colorMode == colorMode)&&(identical(other.customColor, customColor) || other.customColor == customColor)&&(identical(other.motion, motion) || other.motion == motion));
}

@JsonKey(includeFromJson: false, includeToJson: false)
@override
int get hashCode {
    return Object.hashAll([runtimeType,fontScale,activeFontSize,activeFontWeight,textOpacity,activeTextOpacity,activeTextColor,translationFontSize,activeTranslationFontSize,translationSpacing,lineSpacing,alignment,contentAlignment,displayMode,layoutMode,horizontalPadding,activeAnchorUnit,activeAnchorPosition,activeAnchorTarget,selectionAnchorUnit,selectionAnchorPosition,selectionAnchorTarget,showTranslation,colorMode,customColor,motion]);
}

@override
String toString() {
    return 'PlayerLyricSettings(fontScale: $fontScale, activeFontSize: $activeFontSize, activeFontWeight: $activeFontWeight, textOpacity: $textOpacity, activeTextOpacity: $activeTextOpacity, activeTextColor: $activeTextColor, translationFontSize: $translationFontSize, activeTranslationFontSize: $activeTranslationFontSize, translationSpacing: $translationSpacing, lineSpacing: $lineSpacing, alignment: $alignment, contentAlignment: $contentAlignment, displayMode: $displayMode, layoutMode: $layoutMode, horizontalPadding: $horizontalPadding, activeAnchorUnit: $activeAnchorUnit, activeAnchorPosition: $activeAnchorPosition, activeAnchorTarget: $activeAnchorTarget, selectionAnchorUnit: $selectionAnchorUnit, selectionAnchorPosition: $selectionAnchorPosition, selectionAnchorTarget: $selectionAnchorTarget, showTranslation: $showTranslation, colorMode: $colorMode, customColor: $customColor, motion: $motion)';
}


}

/// @nodoc
abstract mixin class _$PlayerLyricSettingsCopyWith<$Res> implements $PlayerLyricSettingsCopyWith<$Res> {
  factory _$PlayerLyricSettingsCopyWith(_PlayerLyricSettings value, $Res Function(_PlayerLyricSettings) _then) = __$PlayerLyricSettingsCopyWithImpl;
@override @useResult
$Res call({
@JsonKey(fromJson: _fontScaleFromJson) double fontScale,@JsonKey(fromJson: _activeFontSizeFromJson) double? activeFontSize,@JsonKey(fromJson: _activeFontWeightFromJson) int activeFontWeight,@JsonKey(fromJson: _textOpacityFromJson) double textOpacity,@JsonKey(fromJson: _activeTextOpacityFromJson) double? activeTextOpacity,@JsonKey(fromJson: _nullableColorFromJson) int? activeTextColor,@JsonKey(fromJson: _translationFontSizeFromJson) double? translationFontSize,@JsonKey(fromJson: _activeTranslationFontSizeFromJson) double? activeTranslationFontSize,@JsonKey(fromJson: _translationSpacingFromJson) double translationSpacing,@JsonKey(fromJson: _lineSpacingFromJson) double lineSpacing,@JsonKey(unknownEnumValue: PlayerLyricAlignment.start) PlayerLyricAlignment alignment,@JsonKey(unknownEnumValue: JsonKey.nullForUndefinedEnumValue) PlayerLyricAlignment? contentAlignment,@JsonKey(unknownEnumValue: PlayerLyricDisplayMode.scrollable) PlayerLyricDisplayMode displayMode,@JsonKey(unknownEnumValue: PlayerLyricLayoutMode.fixed) PlayerLyricLayoutMode layoutMode,@JsonKey(fromJson: _horizontalPaddingFromJson) double horizontalPadding,@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit activeAnchorUnit,@JsonKey(fromJson: _anchorPositionFromJson) double activeAnchorPosition,@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget activeAnchorTarget,@JsonKey(unknownEnumValue: PlayerLyricAnchorUnit.fraction) PlayerLyricAnchorUnit selectionAnchorUnit,@JsonKey(fromJson: _anchorPositionFromJson) double selectionAnchorPosition,@JsonKey(unknownEnumValue: PlayerLyricAnchorTarget.mainText) PlayerLyricAnchorTarget selectionAnchorTarget,@JsonKey(fromJson: _showTranslationFromJson) bool showTranslation,@JsonKey(unknownEnumValue: PlayerLyricColorMode.cover) PlayerLyricColorMode colorMode,@JsonKey(fromJson: _customColorFromJson) int customColor,@JsonKey(unknownEnumValue: PlayerLyricMotion.full) PlayerLyricMotion motion
});




}
/// @nodoc
class __$PlayerLyricSettingsCopyWithImpl<$Res>
    implements _$PlayerLyricSettingsCopyWith<$Res> {
  __$PlayerLyricSettingsCopyWithImpl(this._self, this._then);

  final _PlayerLyricSettings _self;
  final $Res Function(_PlayerLyricSettings) _then;

/// Create a copy of PlayerLyricSettings
/// with the given fields replaced by the non-null parameter values.
@override @pragma('vm:prefer-inline') $Res call({Object? fontScale = null,Object? activeFontSize = freezed,Object? activeFontWeight = null,Object? textOpacity = null,Object? activeTextOpacity = freezed,Object? activeTextColor = freezed,Object? translationFontSize = freezed,Object? activeTranslationFontSize = freezed,Object? translationSpacing = null,Object? lineSpacing = null,Object? alignment = null,Object? contentAlignment = freezed,Object? displayMode = null,Object? layoutMode = null,Object? horizontalPadding = null,Object? activeAnchorUnit = null,Object? activeAnchorPosition = null,Object? activeAnchorTarget = null,Object? selectionAnchorUnit = null,Object? selectionAnchorPosition = null,Object? selectionAnchorTarget = null,Object? showTranslation = null,Object? colorMode = null,Object? customColor = null,Object? motion = null,}) {
  return _then(_PlayerLyricSettings(
fontScale: null == fontScale ? _self.fontScale : fontScale // ignore: cast_nullable_to_non_nullable
as double,activeFontSize: freezed == activeFontSize ? _self.activeFontSize : activeFontSize // ignore: cast_nullable_to_non_nullable
as double?,activeFontWeight: null == activeFontWeight ? _self.activeFontWeight : activeFontWeight // ignore: cast_nullable_to_non_nullable
as int,textOpacity: null == textOpacity ? _self.textOpacity : textOpacity // ignore: cast_nullable_to_non_nullable
as double,activeTextOpacity: freezed == activeTextOpacity ? _self.activeTextOpacity : activeTextOpacity // ignore: cast_nullable_to_non_nullable
as double?,activeTextColor: freezed == activeTextColor ? _self.activeTextColor : activeTextColor // ignore: cast_nullable_to_non_nullable
as int?,translationFontSize: freezed == translationFontSize ? _self.translationFontSize : translationFontSize // ignore: cast_nullable_to_non_nullable
as double?,activeTranslationFontSize: freezed == activeTranslationFontSize ? _self.activeTranslationFontSize : activeTranslationFontSize // ignore: cast_nullable_to_non_nullable
as double?,translationSpacing: null == translationSpacing ? _self.translationSpacing : translationSpacing // ignore: cast_nullable_to_non_nullable
as double,lineSpacing: null == lineSpacing ? _self.lineSpacing : lineSpacing // ignore: cast_nullable_to_non_nullable
as double,alignment: null == alignment ? _self.alignment : alignment // ignore: cast_nullable_to_non_nullable
as PlayerLyricAlignment,contentAlignment: freezed == contentAlignment ? _self.contentAlignment : contentAlignment // ignore: cast_nullable_to_non_nullable
as PlayerLyricAlignment?,displayMode: null == displayMode ? _self.displayMode : displayMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricDisplayMode,layoutMode: null == layoutMode ? _self.layoutMode : layoutMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricLayoutMode,horizontalPadding: null == horizontalPadding ? _self.horizontalPadding : horizontalPadding // ignore: cast_nullable_to_non_nullable
as double,activeAnchorUnit: null == activeAnchorUnit ? _self.activeAnchorUnit : activeAnchorUnit // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorUnit,activeAnchorPosition: null == activeAnchorPosition ? _self.activeAnchorPosition : activeAnchorPosition // ignore: cast_nullable_to_non_nullable
as double,activeAnchorTarget: null == activeAnchorTarget ? _self.activeAnchorTarget : activeAnchorTarget // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorTarget,selectionAnchorUnit: null == selectionAnchorUnit ? _self.selectionAnchorUnit : selectionAnchorUnit // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorUnit,selectionAnchorPosition: null == selectionAnchorPosition ? _self.selectionAnchorPosition : selectionAnchorPosition // ignore: cast_nullable_to_non_nullable
as double,selectionAnchorTarget: null == selectionAnchorTarget ? _self.selectionAnchorTarget : selectionAnchorTarget // ignore: cast_nullable_to_non_nullable
as PlayerLyricAnchorTarget,showTranslation: null == showTranslation ? _self.showTranslation : showTranslation // ignore: cast_nullable_to_non_nullable
as bool,colorMode: null == colorMode ? _self.colorMode : colorMode // ignore: cast_nullable_to_non_nullable
as PlayerLyricColorMode,customColor: null == customColor ? _self.customColor : customColor // ignore: cast_nullable_to_non_nullable
as int,motion: null == motion ? _self.motion : motion // ignore: cast_nullable_to_non_nullable
as PlayerLyricMotion,
  ));
}


}

// dart format on
