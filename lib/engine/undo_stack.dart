import 'dart:typed_data';

import 'package:archive/archive.dart';

import '../core/kp_limits.dart';
import '../models/document.dart';

class UndoEntry {
  UndoEntry({
    required this.layerId,
    required this.beforePacked,
    required this.afterPacked,
    required this.rawBytes,
  });

  final String layerId;
  final Uint8List beforePacked;
  final Uint8List afterPacked;
  final int rawBytes;
}

class UndoStack {
  UndoStack({int? limit, int? memoryBudgetBytes})
      : limit = limit ?? TrackLimits.current.undoSteps,
        memoryBudgetBytes = memoryBudgetBytes ??
            (TrackLimits.current.lite || TrackLimits.current.flushLayerCaches
                ? 64 * 1024 * 1024
                : 192 * 1024 * 1024);

  int limit;
  int memoryBudgetBytes;
  final List<UndoEntry> _undo = <UndoEntry>[];
  final List<UndoEntry> _redo = <UndoEntry>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;
  int get packedBytes =>
      _undo.fold<int>(0, (sum, e) => sum + e.beforePacked.length + e.afterPacked.length) +
      _redo.fold<int>(0, (sum, e) => sum + e.beforePacked.length + e.afterPacked.length);

  void clear() {
    _undo.clear();
    _redo.clear();
  }

  /// Fast raw snapshot used at stroke start. Compression happens on [push].
  Uint8List snapshot(KotaDocument doc, String layerId) {
    final layer = doc.layers.firstWhere((l) => l.id == layerId);
    return Uint8List.fromList(layer.pixels);
  }

  void push({
    required String layerId,
    required Uint8List beforePng,
    required Uint8List afterPng,
  }) {
    final before = _pack(beforePng);
    final after = _pack(afterPng);
    _undo.add(UndoEntry(
      layerId: layerId,
      beforePacked: before,
      afterPacked: after,
      rawBytes: beforePng.length + afterPng.length,
    ));
    _redo.clear();
    _trim();
  }

  void undo(KotaDocument doc) {
    if (_undo.isEmpty) return;
    final entry = _undo.removeLast();
    _apply(doc, entry.layerId, entry.beforePacked);
    _redo.add(entry);
  }

  void redo(KotaDocument doc) {
    if (_redo.isEmpty) return;
    final entry = _redo.removeLast();
    _apply(doc, entry.layerId, entry.afterPacked);
    _undo.add(entry);
  }

  void _trim() {
    while (_undo.length > limit) {
      _undo.removeAt(0);
    }
    while (_undo.length > 1 && packedBytes > memoryBudgetBytes) {
      _undo.removeAt(0);
    }
  }

  void _apply(KotaDocument doc, String layerId, Uint8List packed) {
    final pixels = _unpack(packed);
    for (final layer in doc.layers) {
      if (layer.id == layerId) {
        if (pixels.length == layer.pixels.length) {
          layer.pixels = pixels;
          layer.markDirty();
        }
        return;
      }
    }
  }

  static Uint8List _pack(Uint8List raw) {
    return Uint8List.fromList(const ZLibEncoder().encode(raw));
  }

  static Uint8List _unpack(Uint8List packed) {
    return Uint8List.fromList(const ZLibDecoder().decodeBytes(packed));
  }
}
