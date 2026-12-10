import 'package:material_ui/material_ui.dart';

import '../ink/ink_model.dart';

/// Display-only color matrices; the image file is never changed.
ColorFilter imageFilterMatrix(ImageFilterKind k) => ColorFilter.matrix(switch (k) {
  ImageFilterKind.none => const [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
  ImageFilterKind.warm => const [1.1, 0, 0, 0, 10, 0, 1.0, 0, 0, 4, 0, 0, 0.85, 0, -6, 0, 0, 0, 1, 0],
  ImageFilterKind.cool => const [0.9, 0, 0, 0, -6, 0, 1.0, 0, 0, 2, 0, 0, 1.12, 0, 10, 0, 0, 0, 1, 0],
  ImageFilterKind.mono => const [
    0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0.2126, 0.7152, 0.0722, 0, 0, 0, 0, 0, 1, 0, //
  ],
  ImageFilterKind.sepia => const [
    0.393, 0.769, 0.189, 0, 0, 0.349, 0.686, 0.168, 0, 0, 0.272, 0.534, 0.131, 0, 0, 0, 0, 0, 1, 0, //
  ],
  ImageFilterKind.fade => const [0.8, 0, 0, 0, 40, 0, 0.8, 0, 0, 40, 0, 0, 0.8, 0, 40, 0, 0, 0, 1, 0],
});
