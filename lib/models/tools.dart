enum KotaTool {
  brush,
  eraser,
  smudge,
  fill,
  eyedropper,
  selectRect,
  selectLasso,
  move,
  smartShape,
  vector,
  text,
  gradient,
  liquify,
  retouch,
}

enum ShapeKind { line, rectangle, ellipse, polygon }

enum GradientKind { linear, radial }

enum SymmetryMode { none, vertical, horizontal, quad, radial }

enum LiquifyMode { push, pinch, bloat, twirl, reconstruct }

enum SelectionKind { none, rect, lasso }

enum RetouchKind { smooth, heal, brighten, detail, reshape }
