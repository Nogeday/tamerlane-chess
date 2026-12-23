# Architectural & Design Decisions

- Gradle JVM heap (`android/gradle.properties`): set to `-Xmx4G` because host has 14 GB total RAM (< 16 GB; must not exceed half of RAM).
- Variable font filenames: renamed downloaded variable fonts locally (`ElMessiri-Variable.ttf`, `IBMPlexSans-Variable.ttf`, `IBMPlexSans-Italic-Variable.ttf`) to avoid brackets in asset paths, while keeping exact upstream OFL binaries and `OFL.txt` licenses.
- Kept `material_ui: ^1.1.0` from Flutter 3.50.4's official template because `package:flutter/material.dart` is deprecated as of Flutter 3.47+ and produces analyzer warnings.
- Zobrist hashing uses split 32-bit unsigned `(lo, hi)` integers so hash keys are zero-allocation and bit-exact identical across Dart VM, Android AOT, and Dart Web (where bitwise ops are 32-bit).
- Turkish move notation uses `p` + promotion symbol (`pŞz` for `'K`, `pK` for `'R`, etc.) and `pp` for `'X`, plus `→f3`/`→f8` on 2nd-arrival teleport and `Ş=Hisar(Şz)` on citadel swap for unambiguous readability.


