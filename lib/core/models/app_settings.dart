import 'scan_preset.dart';

/// User preferences persisted on the device.
class AppSettings {
  const AppSettings({
    this.themeMode = 'system',
    this.defaultPreset = ScanPreset.balanced,
    this.rememberLastConfig = true,
    this.hideClosedByDefault = true,
    this.disclaimerAccepted = false,
    this.reduceMotion = false,
  });

  /// `system`, `light` or `dark`.
  final String themeMode;
  final ScanPreset defaultPreset;
  final bool rememberLastConfig;
  final bool hideClosedByDefault;
  final bool disclaimerAccepted;
  final bool reduceMotion;

  AppSettings copyWith({
    String? themeMode,
    ScanPreset? defaultPreset,
    bool? rememberLastConfig,
    bool? hideClosedByDefault,
    bool? disclaimerAccepted,
    bool? reduceMotion,
  }) {
    return AppSettings(
      themeMode: themeMode ?? this.themeMode,
      defaultPreset: defaultPreset ?? this.defaultPreset,
      rememberLastConfig: rememberLastConfig ?? this.rememberLastConfig,
      hideClosedByDefault: hideClosedByDefault ?? this.hideClosedByDefault,
      disclaimerAccepted: disclaimerAccepted ?? this.disclaimerAccepted,
      reduceMotion: reduceMotion ?? this.reduceMotion,
    );
  }

  Map<String, Object?> toJson() => <String, Object?>{
    'themeMode': themeMode,
    'defaultPreset': defaultPreset.name,
    'rememberLastConfig': rememberLastConfig,
    'hideClosedByDefault': hideClosedByDefault,
    'disclaimerAccepted': disclaimerAccepted,
    'reduceMotion': reduceMotion,
  };

  factory AppSettings.fromJson(Map<String, Object?> json) {
    return AppSettings(
      themeMode: (json['themeMode'] as String?) ?? 'system',
      defaultPreset: ScanPreset.values.firstWhere(
        (value) => value.name == json['defaultPreset'],
        orElse: () => ScanPreset.balanced,
      ),
      rememberLastConfig: (json['rememberLastConfig'] as bool?) ?? true,
      hideClosedByDefault: (json['hideClosedByDefault'] as bool?) ?? true,
      disclaimerAccepted: (json['disclaimerAccepted'] as bool?) ?? false,
      reduceMotion: (json['reduceMotion'] as bool?) ?? false,
    );
  }
}
