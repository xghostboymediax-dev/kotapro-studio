enum KotaTool {
  brush,
  pencil,
  airbrush,
  eraser,
  smudge,
  blur,
  sharpen,
  dodge,
  burn,
  sponge,
  fill,
  eyedropper,
  selectRect,
  selectEllipse,
  selectLasso,
  magicWand,
  crop,
  move,
  hand,
  zoom,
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

enum SelectionKind { none, rect, ellipse, lasso, wand }

enum RetouchKind { smooth, heal, brighten, detail, reshape }

bool isPaintTool(KotaTool tool) {
  switch (tool) {
    case KotaTool.brush:
    case KotaTool.pencil:
    case KotaTool.airbrush:
    case KotaTool.eraser:
    case KotaTool.smudge:
    case KotaTool.blur:
    case KotaTool.sharpen:
    case KotaTool.dodge:
    case KotaTool.burn:
    case KotaTool.sponge:
    case KotaTool.retouch:
    case KotaTool.liquify:
      return true;
    default:
      return false;
  }
}

bool isSelectTool(KotaTool tool) {
  switch (tool) {
    case KotaTool.selectRect:
    case KotaTool.selectEllipse:
    case KotaTool.selectLasso:
    case KotaTool.magicWand:
      return true;
    default:
      return false;
  }
}

bool isBrushFamily(KotaTool tool) {
  switch (tool) {
    case KotaTool.brush:
    case KotaTool.pencil:
    case KotaTool.airbrush:
    case KotaTool.eraser:
      return true;
    default:
      return false;
  }
}
