#!/usr/bin/env python3
"""Ensure Android/Windows/macOS scaffolding exists and matches KotaPro identity."""

from __future__ import annotations

import argparse
import shutil
import subprocess
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]


def run(cmd: list[str]) -> None:
    print("+", " ".join(cmd))
    subprocess.check_call(cmd, cwd=ROOT)


def ensure_platforms() -> None:
    missing = [name for name in ("android", "windows", "macos") if not (ROOT / name).exists()]
    if missing:
        flutter = shutil.which("flutter") or "flutter"
        run(
            [
                flutter,
                "create",
                "--platforms=android,windows,macos",
                "--org",
                "studio.kotapro",
                "--project-name",
                "kotapro",
                ".",
            ]
        )


def patch_android() -> None:
    gradle = ROOT / "android" / "app" / "build.gradle.kts"
    text = gradle.read_text(encoding="utf-8")
    text = text.replace('namespace = "studio.kotapro.kotapro"', 'namespace = "studio.kotapro.lite"')
    text = text.replace('applicationId = "studio.kotapro.kotapro"', 'applicationId = "studio.kotapro.lite"')
    text = text.replace("compileSdk = flutter.compileSdkVersion", "compileSdk = maxOf(flutter.compileSdkVersion, 36)")
    text = text.replace("minSdk = flutter.minSdkVersion", "minSdk = 24")
    text = text.replace("targetSdk = flutter.targetSdkVersion", "targetSdk = 36")
    gradle.write_text(text, encoding="utf-8")

    manifest = ROOT / "android" / "app" / "src" / "main" / "AndroidManifest.xml"
    manifest_text = manifest.read_text(encoding="utf-8")
    manifest_text = manifest_text.replace('android:label="kotapro"', 'android:label="KotaPro Lite"')
    if "android:resizeableActivity" not in manifest_text:
        manifest_text = manifest_text.replace(
            'android:exported="true"',
            'android:exported="true"\n            android:resizeableActivity="true"',
        )
    manifest.write_text(manifest_text, encoding="utf-8")

    old_activity = ROOT / "android" / "app" / "src" / "main" / "kotlin" / "studio" / "kotapro" / "kotapro" / "MainActivity.kt"
    new_dir = ROOT / "android" / "app" / "src" / "main" / "kotlin" / "studio" / "kotapro" / "lite"
    new_activity = new_dir / "MainActivity.kt"
    new_dir.mkdir(parents=True, exist_ok=True)
    new_activity.write_text(
        "package studio.kotapro.lite\n\nimport io.flutter.embedding.android.FlutterActivity\n\nclass MainActivity : FlutterActivity()\n",
        encoding="utf-8",
    )
    if old_activity.exists() and old_activity != new_activity:
        old_activity.unlink()

    launch = ROOT / "android" / "app" / "src" / "main" / "res" / "drawable" / "launch_background.xml"
    launch.write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<layer-list xmlns:android="http://schemas.android.com/apk/res/android">
    <item android:drawable="@color/launch_carbon" />
</layer-list>
""",
        encoding="utf-8",
    )
    colors = ROOT / "android" / "app" / "src" / "main" / "res" / "values" / "colors.xml"
    colors.write_text(
        """<?xml version="1.0" encoding="utf-8"?>
<resources>
    <color name="launch_carbon">#171719</color>
</resources>
""",
        encoding="utf-8",
    )


def patch_macos() -> None:
    app_info = ROOT / "macos" / "Runner" / "Configs" / "AppInfo.xcconfig"
    text = app_info.read_text(encoding="utf-8")
    text = text.replace("PRODUCT_NAME = kotapro", "PRODUCT_NAME = KotaPro Studio")
    text = text.replace(
        "PRODUCT_BUNDLE_IDENTIFIER = studio.kotapro.kotapro",
        "PRODUCT_BUNDLE_IDENTIFIER = studio.kotapro.studio",
    )
    app_info.write_text(text, encoding="utf-8")

    pbx = ROOT / "macos" / "Runner.xcodeproj" / "project.pbxproj"
    pbx_text = pbx.read_text(encoding="utf-8")
    pbx_text = pbx_text.replace("kotapro.app", "KotaPro Studio.app")
    pbx_text = pbx_text.replace(
        "studio.kotapro.kotapro.RunnerTests",
        "studio.kotapro.studio.RunnerTests",
    )
    pbx_text = pbx_text.replace(
        'TEST_HOST = "$(BUILT_PRODUCTS_DIR)/KotaPro Studio.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/kotapro";',
        'TEST_HOST = "$(BUILT_PRODUCTS_DIR)/KotaPro Studio.app/$(BUNDLE_EXECUTABLE_FOLDER_PATH)/KotaPro Studio";',
    )
    pbx.write_text(pbx_text, encoding="utf-8")

    scheme = ROOT / "macos" / "Runner.xcodeproj" / "xcshareddata" / "xcschemes" / "Runner.xcscheme"
    scheme_text = scheme.read_text(encoding="utf-8")
    scheme.write_text(scheme_text.replace("kotapro.app", "KotaPro Studio.app"), encoding="utf-8")


def patch_windows() -> None:
    cmake = ROOT / "windows" / "CMakeLists.txt"
    text = cmake.read_text(encoding="utf-8")
    text = text.replace('set(BINARY_NAME "kotapro")', 'set(BINARY_NAME "KotaProStudio")')
    cmake.write_text(text, encoding="utf-8")

    main_cpp = ROOT / "windows" / "runner" / "main.cpp"
    cpp = main_cpp.read_text(encoding="utf-8")
    cpp = cpp.replace('window.Create(L"kotapro"', 'window.Create(L"KotaPro Studio"')
    cpp = cpp.replace("Win32Window::Size size(1280, 720);", "Win32Window::Size size(1440, 900);")
    main_cpp.write_text(cpp, encoding="utf-8")

    rc = ROOT / "windows" / "runner" / "Runner.rc"
    rc_text = rc.read_text(encoding="utf-8")
    rc_text = rc_text.replace('VALUE "FileDescription", "kotapro"', 'VALUE "FileDescription", "KotaPro Studio"')
    rc_text = rc_text.replace('VALUE "InternalName", "kotapro"', 'VALUE "InternalName", "KotaProStudio"')
    rc_text = rc_text.replace('VALUE "OriginalFilename", "kotapro.exe"', 'VALUE "OriginalFilename", "KotaProStudio.exe"')
    rc_text = rc_text.replace('VALUE "ProductName", "kotapro"', 'VALUE "ProductName", "KotaPro Studio"')
    rc.write_text(rc_text, encoding="utf-8")


def main() -> int:
    parser = argparse.ArgumentParser(description=__doc__)
    parser.add_argument("--skip-create", action="store_true")
    args = parser.parse_args()
    if not args.skip_create:
        ensure_platforms()
    if (ROOT / "android").exists():
        patch_android()
    if (ROOT / "windows").exists():
        patch_windows()
    if (ROOT / "macos").exists():
        patch_macos()
    icons = ROOT / "scripts" / "generate_icons.py"
    run([sys.executable, str(icons), "--root", str(ROOT)])
    return 0


if __name__ == "__main__":
    raise SystemExit(main())
