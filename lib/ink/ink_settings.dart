import 'dart:async';
import 'dart:convert';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'ink_canvas.dart';
import 'ink_model.dart';

/// Stylus palette state, kept on the device (not in the note).
class InkSettings {
  const InkSettings({
    this.tool = InkTool.fountain,
    this.pens = defaultPens,
    this.favorites = const [],
    this.rulerOn = false,
  });

  final InkTool tool;
  final Map<InkTool, InkPen> pens;
  final List<InkPen> favorites;
  final bool rulerOn;

  InkPen get current => pens[tool] ?? defaultPens[tool]!;

  InkSettings copyWith({InkTool? tool, Map<InkTool, InkPen>? pens, List<InkPen>? favorites, bool? rulerOn}) =>
      InkSettings(
        tool: tool ?? this.tool,
        pens: pens ?? this.pens,
        favorites: favorites ?? this.favorites,
        rulerOn: rulerOn ?? this.rulerOn,
      );
}

final inkSettingsProvider = NotifierProvider<InkSettingsNotifier, InkSettings>(InkSettingsNotifier.new);

class InkSettingsNotifier extends Notifier<InkSettings> {
  static const _kPens = 'ink_pens', _kFavorites = 'ink_favorites', _kTool = 'ink_tool';
  static const maxFavorites = 8;

  final _ready = Completer<void>();

  /// Completes once the saved settings are loaded.
  Future<void> get ready => _ready.future;

  @override
  InkSettings build() {
    _load();
    return const InkSettings();
  }

  Future<void> _load() async {
    final p = await SharedPreferences.getInstance();
    if (!ref.mounted) return;
    final pens = {...defaultPens};
    try {
      final j = jsonDecode(p.getString(_kPens) ?? '{}') as Map<String, dynamic>;
      for (final e in j.entries) {
        final pen = InkPen.fromJson(e.value as Map<String, dynamic>);
        if (pen != null) pens[pen.tool] = pen;
      }
    } catch (_) {}
    final favs = <InkPen>[];
    try {
      for (final f in jsonDecode(p.getString(_kFavorites) ?? '[]') as List) {
        final pen = InkPen.fromJson(f as Map<String, dynamic>);
        if (pen != null) favs.add(pen);
      }
    } catch (_) {}
    state = state.copyWith(
      tool: InkTool.values.asNameMap()[p.getString(_kTool)] ?? InkTool.fountain,
      pens: pens,
      favorites: favs,
    );
    if (!_ready.isCompleted) _ready.complete();
  }

  Future<void> _save() async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_kPens, jsonEncode({for (final e in state.pens.entries) e.key.name: e.value.toJson()}));
    await p.setString(_kFavorites, jsonEncode([for (final f in state.favorites) f.toJson()]));
    await p.setString(_kTool, state.tool.name);
  }

  Future<void> selectTool(InkTool t) {
    state = state.copyWith(tool: t);
    return _save();
  }

  Future<void> updateCurrent({Color? color, double? width, double? opacity}) {
    state = state.copyWith(
      pens: {
        ...state.pens,
        state.tool: state.current.copyWith(color: color, width: width, opacity: opacity),
      },
    );
    return _save();
  }

  Future<void> pin() {
    final c = state.current;
    if (state.favorites.contains(c) || state.favorites.length >= maxFavorites) return Future.value();
    state = state.copyWith(favorites: [...state.favorites, c]);
    return _save();
  }

  Future<void> unpin(int index) {
    state = state.copyWith(favorites: [...state.favorites]..removeAt(index));
    return _save();
  }

  Future<void> applyFavorite(int index) {
    final f = state.favorites[index];
    state = state.copyWith(tool: f.tool, pens: {...state.pens, f.tool: f});
    return _save();
  }

  void toggleRuler() => state = state.copyWith(rulerOn: !state.rulerOn);
}
