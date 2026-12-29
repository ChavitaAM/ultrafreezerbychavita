import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:ui';

import 'package:external_path/external_path.dart';
import 'package:flutter/material.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:get_it/get_it.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:json_annotation/json_annotation.dart';
import 'package:logging/logging.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'api/download.dart';
import 'main.dart';
import 'service/audio_service.dart';
import 'ui/cached_image.dart';
import 'utils/app_icon_changer.dart';

part 'settings.g.dart';

late Settings settings;

@JsonSerializable()
class Settings {
  //Language
  @JsonKey(defaultValue: null)
  String? language;

  //Main
  @JsonKey(defaultValue: false)
  late bool ignoreInterruptions;
  @JsonKey(defaultValue: false)
  late bool enableEqualizer;

  //Account
  String? arl;
  static const _sessionStorage = FlutterSecureStorage();
  static const _sessionKey = 'refreezer_session';
  static Future<void> _sessionWrites = Future<void>.value();
  @JsonKey(includeFromJson: false)
  @JsonKey(includeToJson: false)
  bool offlineMode = false;

  //Quality
  @JsonKey(defaultValue: AudioQuality.MP3_320)
  late AudioQuality wifiQuality;
  @JsonKey(defaultValue: AudioQuality.MP3_128)
  late AudioQuality mobileQuality;
  @JsonKey(defaultValue: AudioQuality.FLAC)
  late AudioQuality offlineQuality;
  @JsonKey(defaultValue: AudioQuality.FLAC)
  late AudioQuality downloadQuality;

  //Download options
  String? downloadPath;

  @JsonKey(defaultValue: '%artist% - %title%')
  late String downloadFilename;
  @JsonKey(defaultValue: true)
  late bool albumFolder;
  @JsonKey(defaultValue: true)
  late bool artistFolder;
  @JsonKey(defaultValue: false)
  late bool albumDiscFolder;
  @JsonKey(defaultValue: false)
  late bool overwriteDownload;
  @JsonKey(defaultValue: 2)
  late int downloadThreads;
  @JsonKey(defaultValue: false)
  late bool playlistFolder;
  @JsonKey(defaultValue: true)
  late bool downloadLyrics;
  @JsonKey(defaultValue: false)
  late bool trackCover;
  @JsonKey(defaultValue: true)
  late bool albumCover;
  @JsonKey(defaultValue: false)
  late bool nomediaFiles;
  @JsonKey(defaultValue: ', ')
  late String artistSeparator;
  @JsonKey(defaultValue: '%artist% - %title%')
  late String singletonFilename;
  @JsonKey(defaultValue: 1400)
  late int albumArtResolution;
  @JsonKey(defaultValue: [
    'title',
    'album',
    'artist',
    'track',
    'disc',
    'albumArtist',
    'date',
    'label',
    'isrc',
    'upc',
    'trackTotal',
    'bpm',
    'lyrics',
    'genre',
    'contributors',
    'art'
  ])
  late List<String> tags;

  //Appearance
  @JsonKey(defaultValue: Themes.Fusion)
  late Themes theme;
  @JsonKey(defaultValue: false)
  late bool useSystemTheme;
  @JsonKey(defaultValue: true)
  late bool colorGradientBackground;
  @JsonKey(defaultValue: false)
  late bool blurPlayerBackground;
  @JsonKey(defaultValue: 'Deezer')
  late String font;
  @JsonKey(defaultValue: false)
  late bool lyricsVisualizer;
  @JsonKey(defaultValue: null)
  int? displayMode;

  //Colors
  @JsonKey(toJson: _colorToJson, fromJson: _colorFromJson)
  Color primaryColor = const Color(0xFF40D9B0);

  static _colorToJson(Color c) => c.value;
  static _colorFromJson(int? v) => v == null ? const Color(0xFF40D9B0) : Color(v);

  @JsonKey(defaultValue: false)
  bool useArtColor = false;
  StreamSubscription? _useArtColorSub;

  @JsonKey(defaultValue: 'DefaultIcon')
  String? appIcon;

  //Deezer
  @JsonKey(defaultValue: 'en')
  late String deezerLanguage;
  @JsonKey(defaultValue: 'US')
  late String deezerCountry;
  @JsonKey(defaultValue: false)
  late bool logListen;
  @JsonKey(defaultValue: null)
  String? proxyAddress;

  //LastFM
  @JsonKey(defaultValue: null)
  String? lastFMUsername;
  @JsonKey(defaultValue: null)
  String? lastFMPassword;

  //Spotify
  @JsonKey(defaultValue: null)
  String? spotifyClientId;
  @JsonKey(defaultValue: null)
  String? spotifyClientSecret;
  @JsonKey(defaultValue: null)
  SpotifyCredentialsSave? spotifyCredentials;

  Settings({this.downloadPath, this.arl});

  ThemeData get themeData => _fusionTheme(_baseThemeData);

  ThemeData _fusionTheme(ThemeData base) {
    final dark = base.brightness == Brightness.dark;
    final palette = <Themes, List<Color>>{
      Themes.Luxury: [Colors.black, const Color(0xFF191919), const Color(0xFFD4B780)],
      Themes.Glass: [const Color(0xFF20263D), const Color(0xFF424B68), const Color(0xFFD4DFFF)],
      Themes.Studio: [const Color(0xFF17191A), const Color(0xFF303638), const Color(0xFF8AD9B5)],
      Themes.Fusion: [Colors.black, const Color(0xFF292439), const Color(0xFFC7A9E8)],
    };
    final colors = dark ? palette[theme] : null;
    final background = colors?[0] ?? (dark ? Colors.black : Colors.white);
    final surface = colors?[1] ?? (dark ? const Color(0xFF14141B) : const Color(0xFFF5F3FA));
    final accent = colors?[2] ?? primaryColor;
    return base.copyWith(
      scaffoldBackgroundColor: background,
      primaryColor: accent,
      pageTransitionsTheme: const PageTransitionsTheme(builders: {TargetPlatform.android: CupertinoPageTransitionsBuilder(), TargetPlatform.iOS: CupertinoPageTransitionsBuilder()}),
      iconTheme: base.iconTheme.copyWith(size: 24),
      iconButtonTheme: IconButtonThemeData(style: IconButton.styleFrom(iconSize: 24, minimumSize: const Size(48, 48), padding: const EdgeInsets.all(12))),
      listTileTheme: base.listTileTheme.copyWith(contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 5), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16))),
      filledButtonTheme: FilledButtonThemeData(style: FilledButton.styleFrom(backgroundColor: accent, foregroundColor: ThemeData.estimateBrightnessForColor(accent) == Brightness.dark ? Colors.white : Colors.black, minimumSize: const Size(0, 52), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))),
      outlinedButtonTheme: OutlinedButtonThemeData(style: OutlinedButton.styleFrom(foregroundColor: accent, minimumSize: const Size(0, 48), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)))),
      bottomSheetTheme: base.bottomSheetTheme.copyWith(backgroundColor: surface, shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(28)))),
      dividerTheme: base.dividerTheme.copyWith(color: accent.withOpacity(.12), space: 20),
      colorScheme: base.colorScheme.copyWith(primary: accent, secondary: accent, surface: surface),
      sliderTheme: base.sliderTheme.copyWith(activeTrackColor: accent, thumbColor: accent),
      appBarTheme: base.appBarTheme.copyWith(backgroundColor: background, elevation: 0, centerTitle: false, titleTextStyle: TextStyle(color: dark ? Colors.white : Colors.black, fontSize: 23, fontWeight: FontWeight.w700)),
      cardTheme: CardThemeData(color: surface, elevation: 0, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20))),
      inputDecorationTheme: InputDecorationTheme(filled: true, fillColor: surface, border: OutlineInputBorder(borderRadius: BorderRadius.circular(18), borderSide: BorderSide.none)),
      dialogTheme: base.dialogTheme.copyWith(backgroundColor: surface, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24))),
      navigationBarTheme: NavigationBarThemeData(backgroundColor: surface, indicatorColor: accent.withOpacity(.22), elevation: 0, height: 66, labelTextStyle: WidgetStatePropertyAll(TextStyle(color: dark ? Colors.white : Colors.black, fontSize: 11, fontWeight: FontWeight.w600)), iconTheme: WidgetStatePropertyAll(IconThemeData(size: 24, color: dark ? Colors.white : Colors.black))),
    );
  }

  ThemeData get _baseThemeData {
    //System theme
    if (useSystemTheme) {
      if (PlatformDispatcher.instance.platformBrightness == Brightness.light) {
        return _themeData[Themes.Light]!;
      } else {
        if (theme == Themes.Light) return _themeData[Themes.Dark]!;
        return _themeData[theme] ?? _themeData[Themes.Black]!;
      }
    }
    //Theme
    return _themeData[theme] ?? _themeData[Themes.Black]!;
  }

  //Get all available fonts
  List<String> get fonts {
    return ['Deezer', ...GoogleFonts.asMap().keys];
  }

  // Get all available app icons
  List<String> get availableIcons {
    return AppIconChanger.availableIcons.map((icon) => icon.key).toList();
  }

  //JSON to forward into download service
  Map getServiceSettings() {
    return {'json': jsonEncode(toJson())};
  }

  Future<void> updateAppIcon(String iconKey) async {
    try {
      LauncherIcon icon =
          LauncherIcon.values.firstWhere((e) => e.key == iconKey);
      await AppIconChanger.changeIcon(icon);
      appIcon = iconKey;
      await save();
    } catch (e) {
      Logger.root.severe('Error updating app icon: $e');
    }
  }

  void updateUseArtColor(bool v) {
    useArtColor = v;
    if (v) {
      //On media item change set color
      _useArtColorSub =
          GetIt.I<AudioPlayerHandler>().mediaItem.listen((event) async {
        if (event == null || event.artUri == null) return;
        primaryColor =
            await imagesDatabase.getPrimaryColor(event.artUri.toString());
        updateTheme();
      });
    } else {
      //Cancel stream subscription
      _useArtColorSub?.cancel();
      _useArtColorSub = null;
    }
  }

  SliderThemeData get _sliderTheme => SliderThemeData(
      thumbColor: primaryColor,
      activeTrackColor: primaryColor,
      inactiveTrackColor: primaryColor.withOpacity(0.2));

  //Load settings/init
  Future<Settings> loadSettings() async {
    String path = await getPath();
    File f = File(path);
    if (await f.exists()) {
      String data = await f.readAsString();
      final json = jsonDecode(data) as Map<String, dynamic>;
      final loaded = Settings.fromJson(json);
      final stored = await _sessionStorage.read(key: _sessionKey);
      loaded.arl = stored ?? loaded.arl;
      if (json.containsKey('arl')) {
        if (loaded.arl != null) {
          await _sessionStorage.write(key: _sessionKey, value: loaded.arl);
        }
        json.remove('arl');
        await f.writeAsString(jsonEncode(json), flush: true);
      }
      return loaded;
    }
    Settings s = Settings.fromJson({});
    //Set default path, because async
    s.downloadPath = (await ExternalPath.getExternalStoragePublicDirectory(
        ExternalPath.DIRECTORY_MUSIC));
    await s.save();
    return s;
  }

  Future save() async {
    final token = arl;
    final json = toJson()..remove('arl');
    final previous = _sessionWrites;
    final next = previous.catchError((Object _) {}).then((_) async {
      if (token == null || token.isEmpty) {
        await _sessionStorage.delete(key: _sessionKey);
      } else {
        await _sessionStorage.write(key: _sessionKey, value: token);
      }
      final f = File(await getPath());
      await f.writeAsString(jsonEncode(json), flush: true);
    });
    _sessionWrites = next;
    await next;
    downloadManager.updateServiceSettings();
  }

  Future updateAudioServiceQuality() async {
    await GetIt.I<AudioPlayerHandler>().updateQueueQuality();
    //Send wifi & mobile quality to audio service isolate
    //await GetIt.I<AudioPlayerHandler>().customAction(
    //    'updateQuality', {'mobileQuality': getQualityInt(mobileQuality), 'wifiQuality': getQualityInt(wifiQuality)});
  }

  //AudioQuality to deezer int
  int getQualityInt(AudioQuality q) {
    switch (q) {
      case AudioQuality.MP3_128:
        return 1;
      case AudioQuality.MP3_320:
        return 3;
      case AudioQuality.FLAC:
        return 9;
      //Deezer default
      default:
        return 8;
    }
  }

  //Check if is dark, can't use theme directly, because of system themes, and Theme.of(context).brightness broke
  bool get isDark {
    if (useSystemTheme) {
      if (PlatformDispatcher.instance.platformBrightness == Brightness.light) {
        return false;
      }
      return true;
    }
    if (theme == Themes.Light) return false;
    return true;
  }

  static const deezerBg = Color(0xFF1F1A16);
  static const deezerBottom = Color(0xFF1b1714);
  TextTheme? get textTheme => (font == 'Deezer')
      ? null
      : GoogleFonts.getTextTheme(font,
          isDark ? ThemeData.dark().textTheme : ThemeData.light().textTheme);
  String? get _fontFamily => (font == 'Deezer') ? 'MabryPro' : null;

  //Overrides for the non-deprecated buttons to look like the old ones
  OutlinedButtonThemeData get outlinedButtonTheme => OutlinedButtonThemeData(
          style: ButtonStyle(
        foregroundColor:
            WidgetStateProperty.all(isDark ? Colors.white : Colors.black),
        side: WidgetStateProperty.all(BorderSide(color: Colors.grey.shade800)),
      ));
  TextButtonThemeData get textButtonTheme => TextButtonThemeData(
          style: ButtonStyle(
        foregroundColor:
            WidgetStateProperty.all(isDark ? Colors.white : Colors.black),
      ));

  Map<Themes, ThemeData> get _themeData => {
        Themes.Light: ThemeData(
            useMaterial3: false,
            brightness: Brightness.light,
            textTheme: textTheme,
            fontFamily: _fontFamily,
            primaryColor: primaryColor,
            sliderTheme: _sliderTheme,
            outlinedButtonTheme: outlinedButtonTheme,
            textButtonTheme: textButtonTheme,
            colorScheme: ColorScheme.fromSwatch().copyWith(
                secondary: primaryColor, brightness: Brightness.light),
            checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            radioTheme: RadioThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
              trackColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            bottomAppBarTheme:
                const BottomAppBarTheme(color: Color(0xfff5f5f5))),
        Themes.Dark: ThemeData(
            useMaterial3: false,
            brightness: Brightness.dark,
            textTheme: textTheme,
            fontFamily: _fontFamily,
            primaryColor: primaryColor,
            sliderTheme: _sliderTheme,
            outlinedButtonTheme: outlinedButtonTheme,
            textButtonTheme: textButtonTheme,
            colorScheme: ColorScheme.fromSwatch()
                .copyWith(secondary: primaryColor, brightness: Brightness.dark),
            checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            radioTheme: RadioThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
              trackColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            bottomAppBarTheme:
                const BottomAppBarTheme(color: Color(0xff424242))),
        Themes.Deezer: ThemeData(
            useMaterial3: false,
            brightness: Brightness.dark,
            textTheme: textTheme,
            fontFamily: _fontFamily,
            primaryColor: primaryColor,
            sliderTheme: _sliderTheme,
            scaffoldBackgroundColor: deezerBg,
            bottomSheetTheme:
                const BottomSheetThemeData(backgroundColor: deezerBottom),
            cardColor: deezerBg,
            outlinedButtonTheme: outlinedButtonTheme,
            textButtonTheme: textButtonTheme,
            colorScheme: ColorScheme.fromSwatch().copyWith(
                secondary: primaryColor,
                surface: deezerBg,
                brightness: Brightness.dark),
            checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            radioTheme: RadioThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
              trackColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            bottomAppBarTheme: const BottomAppBarTheme(color: deezerBottom), dialogTheme: DialogThemeData(backgroundColor: deezerBottom)),
        Themes.Black: ThemeData(
            useMaterial3: false,
            brightness: Brightness.dark,
            textTheme: textTheme,
            fontFamily: _fontFamily,
            primaryColor: primaryColor,
            scaffoldBackgroundColor: Colors.black,
            sliderTheme: _sliderTheme,
            bottomSheetTheme: const BottomSheetThemeData(
              backgroundColor: Colors.black,
            ),
            outlinedButtonTheme: outlinedButtonTheme,
            textButtonTheme: textButtonTheme,
            colorScheme: ColorScheme.fromSwatch().copyWith(
                secondary: primaryColor,
                surface: Colors.black,
                brightness: Brightness.dark),
            checkboxTheme: CheckboxThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            radioTheme: RadioThemeData(
              fillColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            switchTheme: SwitchThemeData(
              thumbColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
              trackColor: WidgetStateProperty.resolveWith<Color?>(
                  (Set<WidgetState> states) {
                if (states.contains(WidgetState.disabled)) {
                  return null;
                }
                if (states.contains(WidgetState.selected)) {
                  return primaryColor;
                }
                return null;
              }),
            ),
            bottomAppBarTheme: const BottomAppBarTheme(color: Colors.black), dialogTheme: DialogThemeData(backgroundColor: Colors.black))
      };

  Future<String> getPath() async =>
      p.join((await getApplicationDocumentsDirectory()).path, 'settings.json');

  //JSON
  factory Settings.fromJson(Map<String, dynamic> json) =>
      _$SettingsFromJson(json);
  Map<String, dynamic> toJson() => _$SettingsToJson(this);
}

enum AudioQuality { MP3_128, MP3_320, FLAC, ASK }

enum Themes { Light, Dark, Deezer, Black, Luxury, Glass, Studio, Fusion }

@JsonSerializable()
class SpotifyCredentialsSave {
  String? accessToken;
  String? refreshToken;
  List<String>? scopes;
  DateTime? expiration;

  SpotifyCredentialsSave(
      {this.accessToken, this.refreshToken, this.scopes, this.expiration});

  //JSON
  factory SpotifyCredentialsSave.fromJson(Map<String, dynamic> json) =>
      _$SpotifyCredentialsSaveFromJson(json);
  Map<String, dynamic> toJson() => _$SpotifyCredentialsSaveToJson(this);
}
