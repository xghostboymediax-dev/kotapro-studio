# KotaPro Studio

KotaPro Studio is a painting and photo app for your computer. It works offline. There is no subscription.

- **Windows and Mac:** KotaPro Studio
- **Android tablet:** KotaPro Lite

## Download

There is not a public website download yet. The setup files are created by the **Build KotaPro** job after the project is built.

When a build finishes:

1. Open the project page.
2. Open the latest **Build KotaPro** run.
3. Download the file for your device:
   - Windows setup wizard: `KotaPro-Studio-Setup-x64.exe`
   - Mac setup wizard: `KotaPro-Studio.pkg`
   - Mac disk image: `KotaPro-Studio.dmg`
   - Android tablet: `KotaPro-Lite.apk`

Use the setup wizard if you want a normal install, like other programs.

## Install on Windows

1. Download `KotaPro-Studio-Setup-x64.exe`.
2. Double-click the file.
3. If Windows asks, allow the installer to make changes.
4. Click **Next**.
5. Read the license agreement. It says you may use KotaPro, and you may not duplicate or share it. Choose **I accept the agreement**, then click **Next**.
6. Leave the folder as `C:\Program Files\KotaPro Studio`, or pick another folder.
7. Keep the Start menu and desktop shortcut boxes checked if you want them.
8. Click **Install**, then **Finish**.

KotaPro Studio will appear in the Start menu. To remove it later, use **Settings → Apps → KotaPro Studio → Uninstall**.

A portable zip is also available if you do not want an installer: `KotaPro-Studio-Portable.zip`. Unzip it and open `KotaProStudio.exe`.

## Install on Mac

### Setup wizard

1. Download `KotaPro-Studio.pkg`.
2. Double-click the file.
3. Click **Continue**.
4. Read the license agreement. It says you may use KotaPro, and you may not duplicate or share it. Click **Agree**.
5. Click **Install**.
6. Enter your Mac password if asked.
7. Open **KotaPro Studio** from Applications or Launchpad.

The wizard installs the app in the Applications folder.

### Disk image

1. Download `KotaPro-Studio.dmg`.
2. Double-click it.
3. Drag **KotaPro Studio** onto the **Applications** folder.
4. Open the app from Applications.

If Mac says the installer or app cannot be opened, open **System Settings → Privacy & Security**, then choose **Open Anyway**. You can also right-click the file and choose **Open**.

## Install on an Android tablet

1. Download `KotaPro-Lite.apk`.
2. Open the file on the tablet.
3. Allow install from this source if Android asks.
4. Tap **Install**, then open **KotaPro Lite**.

## First time you open the app

KotaPro opens with a dark splash screen, then the license agreement.
Check **I have read and agree to the license agreement**, then click **Accept and continue**.
The same rule applies here: do not duplicate or share the software.

## Using the app

- **Simple** mode keeps the canvas clean and the tools large.
- **Studio** mode shows layers, brushes, and extra panels.
- **Photo** mode is for adjusting pictures.
- Open or import `.kdp`, `.psd`, `.ora`, legacy `.kota` / `.kota.json`, and photos (PNG, JPEG, WebP, TIFF, BMP, GIF, TGA, ICO).
- Save layered work as a `.kdp` KotaPro Document. `.kdp` is a Photoshop-compatible PSD, so the same file opens as a layered document in Adobe Photoshop.
- New Document, Image Size, Canvas Size, and Crop keep PPI (`px`, `in`, `cm`, `mm`, `pt`, `pc`) and add Lock Aspect Ratio, `X × X` square lock, Swap, and presets such as `1:1`, `9:16`, and `16:9`. Pixel Scale (`1×1`, `2×2`, …) can show a Pixel Grid and snap tools to cells.
- Export `.kdp`, `.psd`, PNG, JPEG, WebP, TIFF, BMP, or GIF.

## For developers

```bash
flutter pub get
python3 scripts/bootstrap_platforms.py --skip-create
flutter analyze
flutter test
```

Windows builds need a Windows machine. Mac builds need a Mac. The GitHub workflow is `.github/workflows/build.yml`. Origin/Depot builds for Mac and Android are in `.depot/workflows/build.yml`.

`.kdp` files start with the Photoshop `8BPS` header and store KotaPro metadata in image resource `4010`. Legacy `.kota` projects still open.
