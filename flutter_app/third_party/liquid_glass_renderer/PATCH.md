# Local patch on liquid_glass_renderer 0.2.0-dev.4

Flutter 3.47 and later store Impeller OpenGL ES render-to-texture content
top-down. This package version still flips the Y coordinate of those samples
whenever `IMPELLER_TARGET_OPENGLES` is defined, which mirrors the backdrop.
On the quotes calendar that made the bottom nav sample the header.

The shader flips now run only when the engine does not define
`IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED`, matching Flutter's migration guard.
The Dart API is unchanged.
