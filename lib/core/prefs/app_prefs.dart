import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../brand.dart';
import '../kp_limits.dart';
import '../theme/kota_theme.dart';

enum WorkspaceMode { simple, studio, photo }

enum ToolbarSide { left, right }

class AppPrefs extends ChangeNotifier {
  AppPrefs({
    this.theme = KotaThemeKind.dark,
    WorkspaceMode? defaultMode,
    this.toolbarSide = ToolbarSide.left,
    this.uiScale = 1.0,
    this.accent = KotaBrand.vermilion,
    this.memorySaver = false,
    this.eulaAccepted = false,
    this.pressureSensitivity = true,
    this.brushCursor = true,
    this.defaultSaveFormat = 'kdp',
    Set<String>? favoriteBrushIds,
  })  : defaultMode = defaultMode ??
            (TrackLimits.current.defaultSimpleMode
                ? WorkspaceMode.simple
                : WorkspaceMode.studio),
        favoriteBrushIds = favoriteBrushIds ?? <String>{};

  KotaThemeKind theme;
  WorkspaceMode defaultMode;
  ToolbarSide toolbarSide;
  double uiScale;
  Color accent;
  bool memorySaver;
  bool eulaAccepted;
  bool pressureSensitivity;
  bool brushCursor;
  String defaultSaveFormat;
  final Set<String> favoriteBrushIds;

  TrackLimits get limits => TrackLimits.current.withMemorySaver(memorySaver);

  static Future<AppPrefs> load() async {
    try {
      final store = await SharedPreferences.getInstance();
      final fav = store.getStringList('favoriteBrushIds') ?? const <String>[];
      return AppPrefs(
        theme: store.getString('theme') == 'light'
            ? KotaThemeKind.light
            : KotaThemeKind.dark,
        defaultMode: _modeFrom(store.getString('defaultMode')),
        toolbarSide: store.getString('toolbarSide') == 'right'
            ? ToolbarSide.right
            : ToolbarSide.left,
        uiScale: store.getDouble('uiScale') ?? 1.0,
        accent: Color(store.getInt('accent') ?? KotaBrand.vermilion.toARGB32()),
        memorySaver: store.getBool('memorySaver') ?? false,
        eulaAccepted: store.getBool('eulaAccepted') ?? false,
        pressureSensitivity: store.getBool('pressureSensitivity') ?? true,
        brushCursor: store.getBool('brushCursor') ?? true,
        defaultSaveFormat: store.getString('defaultSaveFormat') ?? 'kdp',
        favoriteBrushIds: fav.toSet(),
      );
    } catch (_) {
      return AppPrefs();
    }
  }

  factory AppPrefs.memory() => AppPrefs();

  Future<void> persist() async {
    notifyListeners();
    try {
      final store = await SharedPreferences.getInstance();
      await store.setString(
        'theme',
        theme == KotaThemeKind.light ? 'light' : 'dark',
      );
      await store.setString('defaultMode', defaultMode.name);
      await store.setString('toolbarSide', toolbarSide.name);
      await store.setDouble('uiScale', uiScale);
      await store.setInt('accent', accent.toARGB32());
      await store.setBool('memorySaver', memorySaver);
      await store.setBool('eulaAccepted', eulaAccepted);
      await store.setBool('pressureSensitivity', pressureSensitivity);
      await store.setBool('brushCursor', brushCursor);
      await store.setString('defaultSaveFormat', defaultSaveFormat);
      await store.setStringList('favoriteBrushIds', favoriteBrushIds.toList());
    } catch (_) {
      // Tests and headless environments may not provide a preference store.
    }
  }

  void resetDefaults() {
    theme = KotaThemeKind.dark;
    defaultMode = TrackLimits.current.defaultSimpleMode ? WorkspaceMode.simple : WorkspaceMode.studio;
    toolbarSide = ToolbarSide.left;
    uiScale = 1.0;
    accent = KotaBrand.vermilion;
    memorySaver = false;
    pressureSensitivity = true;
    brushCursor = true;
    defaultSaveFormat = 'kdp';
    persist();
  }

  void toggleFavorite(String brushId) {
    if (!favoriteBrushIds.add(brushId)) {
      favoriteBrushIds.remove(brushId);
    }
    persist();
  }

  static WorkspaceMode? _modeFrom(String? raw) {
    switch (raw) {
      case 'simple':
        return WorkspaceMode.simple;
      case 'studio':
        return WorkspaceMode.studio;
      case 'photo':
        return WorkspaceMode.photo;
      default:
        return null;
    }
  }
}
