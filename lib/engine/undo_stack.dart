import 'dart:typed_data';

import 'package:image/image.dart' as img;

import '../core/kp_limits.dart';
import '../models/document.dart';
import '../io/image_codec.dart';

class UndoEntry {
  UndoEntry({
    required this.layerId,
    required this.beforePng,
    required this.afterPng,
  });

  final String layerId;
  final Uint8List beforePng;
  final Uint8List afterPng;
}

class UndoStack {
  UndoStack({int? limit}) : limit = limit ?? TrackLimits.current.undoSteps;

  int limit;
  final List<UndoEntry> _undo = <UndoEntry>[];
  final List<UndoEntry> _redo = <UndoEntry>[];

  bool get canUndo => _undo.isNotEmpty;
  bool get canRedo => _redo.isNotEmpty;
  int get undoCount => _undo.length;

  void clear() {
    _undo.clear();
    _redo.clear();
  }

  Uint8List snapshot(KotaDocument doc, String layerId) {
    final layer = doc.layers.firstWhere((l) => l.id == layerId);
    return ImageCodec.encodePng(layer.pixels, doc.width, doc.height);
  }

  void push({
    required String layerId,
    required Uint8List beforePng,
    required Uint8List afterPng,
  }) {
    _undo.add(UndoEntry(layerId: layerId, beforePng: beforePng, afterPng: afterPng));
    _redo.clear();
    while (_undo.length > limit) {
      _undo.removeAt(0);
    }
  }

  void undo(KotaDocument doc) {
    if (_undo.isEmpty) return;
    final entry = _undo.removeLast();
    _apply(doc, entry.layerId, entry.beforePng);
    _redo.add(entry);
  }

  void redo(KotaDocument doc) {
    if (_redo.isEmpty) return;
    final entry = _redo.removeLast();
    _apply(doc, entry.layerId, entry.afterPng);
    _undo.add(entry);
  }

  void _apply(KotaDocument doc, String layerId, Uint8List png) {
    final decoded = img.decodePng(png);
    if (decoded == null) return;
    for (final layer in doc.layers) {
      if (layer.id == layerId) {
        layer.pixels = ImageCodec.rgbaFromImage(decoded);
        return;
      }
    }
  }
}
