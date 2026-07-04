# Knowraa Desktop — Distribution Guide

Step-by-step instructions for packaging **Knowraa Desktop** for distribution outside the Mac App Store using **Developer ID** signing and notarization.

**Project defaults:** Bundle ID `com.knowraa.desktop` · Version `1.0` · Build `1` · `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`

All commands assume the repo root:

```bash
cd /Users/jayesh/WorkZone/AI/Knowraa-Native
```

---

## 1. Signing Setup (One-Time)

### Enroll in Apple Developer Program

1. Go to [developer.apple.com/programs/enroll](https://developer.apple.com/programs/enroll)
2. Enroll ($99/year) and wait for approval (usually 24–48 hours)

### Create Developer ID Certificate

**In Xcode (recommended):**

1. **Xcode → Settings → Accounts** → select your Apple ID → **Manage Certificates…**
2. Click **+** → **Developer ID Application**

**Verify from terminal:**

```bash
security find-identity -v -p codesigning
```

Expected output includes:

```
"Developer ID Application: Your Name (TEAMID)"
```

### Configure the KnowraaDesktop Target

Open the project:

```bash
open KnowraaDesktop/KnowraaDesktop.xcodeproj
```

In **Signing & Capabilities**:

| Setting | Value |
|---------|-------|
| Team | Your Apple Developer Team |
| Bundle Identifier | `com.knowraa.desktop` |
| Signing Certificate | **Developer ID Application** |
| Provisioning Profile | Automatic |

Set the archive build configuration:

1. **Product → Scheme → Edit Scheme…**
2. **Archive** → Build Configuration → **Release**

Verify signing settings:

```bash
cd KnowraaDesktop

xcodebuild -showBuildSettings -scheme KnowraaDesktop -configuration Release \
  | grep -E 'PRODUCT_BUNDLE_IDENTIFIER|DEVELOPMENT_TEAM|CODE_SIGN_IDENTITY'
```

Expected:

```
CODE_SIGN_IDENTITY = Developer ID Application
PRODUCT_BUNDLE_IDENTIFIER = com.knowraa.desktop
DEVELOPMENT_TEAM = XXXXXXXXXX
```

### Store Notarization Credentials (One-Time)

Create an app-specific password at [appleid.apple.com](https://appleid.apple.com), then:

```bash
xcrun notarytool store-credentials "knowraa-notarize" \
  --apple-id "you@example.com" \
  --team-id "XXXXXXXXXX" \
  --password "xxxx-xxxx-xxxx-xxxx"
```

Replace `XXXXXXXXXX`, `you@example.com`, and the password with your values.

---

## 2. Pre-Archive Checklist

### Build the Sidecar Binary

```bash
./sidecar/build_sidecar.sh
```

Verify:

```bash
ls -lh KnowraaDesktop/Resources/knowraa-sidecar
file KnowraaDesktop/Resources/knowraa-sidecar
```

Expected: executable Mach-O binary.

**Xcode setup (one-time):** In **Build Phases → Copy Files**:

- Destination: **Executables**
- Add `knowraa-sidecar` from `KnowraaDesktop/Resources/`
- Uncheck **Copy only when installing**

### Generate App Icons (If Not Done)

```bash
./scripts/generate_icons.sh path/to/knowraa-icon-1024.png
```

### Clean Release Build (Zero Warnings)

```bash
cd KnowraaDesktop

xcodebuild clean build \
  -scheme KnowraaDesktop \
  -configuration Release \
  -derivedDataPath ../build/DerivedData \
  SWIFT_TREAT_WARNINGS_AS_ERRORS=YES \
  MACOSX_DEPLOYMENT_TARGET=13.0
```

Fix all warnings before archiving. `SWIFT_TREAT_WARNINGS_AS_ERRORS=YES` is already enabled in the project.

### Verify Sidecar Is Bundled

```bash
ls -lh ../build/DerivedData/Build/Products/Release/KnowraaDesktop.app/Contents/MacOS/knowraa-sidecar
```

### Confirm Version Numbers

```bash
/usr/libexec/PlistBuddy -c "Print :CFBundleShortVersionString" \
  ../build/DerivedData/Build/Products/Release/KnowraaDesktop.app/Contents/Info.plist

/usr/libexec/PlistBuddy -c "Print :CFBundleVersion" \
  ../build/DerivedData/Build/Products/Release/KnowraaDesktop.app/Contents/Info.plist
```

Update in **Xcode → Target → General → Version / Build** before each release.

### Checklist

- [ ] `./sidecar/build_sidecar.sh` → binary at `KnowraaDesktop/Resources/knowraa-sidecar`
- [ ] Copy Files build phase: `knowraa-sidecar` → **Executables** (Copy only when installing **unchecked**)
- [ ] `./scripts/generate_icons.sh` run (icons in `AppIcon.appiconset/`)
- [ ] Release build succeeds with **no warnings** (`SWIFT_TREAT_WARNINGS_AS_ERRORS=YES`)
- [ ] Deployment Target: **macOS 13.0** (spec) — project may currently be 14.0; align if needed
- [ ] Version (`MARKETING_VERSION`) and Build (`CURRENT_PROJECT_VERSION`) set

---

## 3. Archive

### GUI Workflow (Recommended)

1. Select scheme **KnowraaDesktop**, destination **Any Mac**
2. **Product → Archive**
3. In **Organizer**, select the archive → **Distribute App**
4. Choose **Developer ID** → **Upload** (Apple notarizes automatically)
5. Export as **Export Notarized App** → save to e.g. `export/`

Result: `export/KnowraaDesktop.app`

### CLI Alternative

Create `build/ExportOptions.plist` (replace `TEAMID`):

```bash
cat > build/ExportOptions.plist << 'EOF'
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>method</key>
    <string>developer-id</string>
    <key>teamID</key>
    <string>TEAMID</string>
    <key>signingStyle</key>
    <string>automatic</string>
</dict>
</plist>
EOF
```

Archive and export:

```bash
cd KnowraaDesktop

xcodebuild archive \
  -scheme KnowraaDesktop \
  -configuration Release \
  -archivePath ../build/KnowraaDesktop.xcarchive \
  -derivedDataPath ../build/DerivedData

xcodebuild -exportArchive \
  -archivePath ../build/KnowraaDesktop.xcarchive \
  -exportOptionsPlist ../build/ExportOptions.plist \
  -exportPath ../export
```

Verify the exported app:

```bash
codesign --verify --deep --strict --verbose=2 export/KnowraaDesktop.app

spctl --assess --type exec --verbose export/KnowraaDesktop.app
```

Expected: `source=Notarized Developer ID`

---

## 4. Create DMG

Install `create-dmg`:

```bash
brew install create-dmg
```

Set version and paths:

```bash
cd /Users/jayesh/WorkZone/AI/Knowraa-Native

VERSION="1.0.0"
ICNS="KnowraaDesktop/KnowraaDesktop/Assets.xcassets/AppIcon.appiconset/KnowraaDesktop.icns"
APP="export/KnowraaDesktop.app"
DMG="Knowraa-${VERSION}.dmg"

rm -f "$DMG"
```

Create the DMG:

```bash
create-dmg \
  --volname "Knowraa" \
  --volicon "$ICNS" \
  --window-size 540 380 \
  --icon-size 128 \
  --icon "KnowraaDesktop.app" 130 170 \
  --hide-extension "KnowraaDesktop.app" \
  --app-drop-link 410 170 \
  "$DMG" \
  "$APP"
```

Output: `Knowraa-1.0.0.dmg` in the repo root.

### Optional: Notarize the DMG Separately

If the DMG was not notarized during export:

```bash
xcrun notarytool submit "Knowraa-${VERSION}.dmg" \
  --keychain-profile "knowraa-notarize" \
  --wait

xcrun stapler staple "Knowraa-${VERSION}.dmg"
```

---

## 5. Notarization Verification

Verify the exported app:

```bash
spctl --assess --type exec --verbose export/KnowraaDesktop.app
```

Verify the DMG:

```bash
spctl --assess --type open --context context:primary-signature --verbose "Knowraa-1.0.0.dmg"
```

Expected:

```
Knowraa-1.0.0.dmg: accepted
source=Notarized Developer ID
```

Additional checks:

```bash
# Gatekeeper on mounted volume
hdiutil attach "Knowraa-1.0.0.dmg" -nobrowse -quiet
spctl --assess --type exec --verbose "/Volumes/Knowraa/KnowraaDesktop.app"
hdiutil detach "/Volumes/Knowraa" -quiet

# Staple ticket present on app
stapler validate export/KnowraaDesktop.app
```

---

## Quick Reference — Full Release Sequence

```bash
cd /Users/jayesh/WorkZone/AI/Knowraa-Native

# 1. Build sidecar
./sidecar/build_sidecar.sh

# 2. Clean Release build
cd KnowraaDesktop
xcodebuild clean build -scheme KnowraaDesktop -configuration Release \
  -derivedDataPath ../build/DerivedData SWIFT_TREAT_WARNINGS_AS_ERRORS=YES
cd ..

# 3. Archive (GUI: Product → Archive → Distribute → Developer ID → Export Notarized App)
#    Result: export/KnowraaDesktop.app

# 4. Create DMG
create-dmg \
  --volname "Knowraa" \
  --volicon "KnowraaDesktop/KnowraaDesktop/Assets.xcassets/AppIcon.appiconset/KnowraaDesktop.icns" \
  --window-size 540 380 \
  --icon-size 128 \
  --icon "KnowraaDesktop.app" 130 170 \
  --hide-extension "KnowraaDesktop.app" \
  --app-drop-link 410 170 \
  "Knowraa-1.0.0.dmg" \
  "export/KnowraaDesktop.app"

# 5. Verify
spctl --assess --type open --context context:primary-signature --verbose "Knowraa-1.0.0.dmg"
```

---

## Bundle Layout (Reference)

After a successful build, the app bundle should contain:

```
KnowraaDesktop.app/
└── Contents/
    └── MacOS/
        ├── KnowraaDesktop          ← Swift app binary
        └── knowraa-sidecar         ← Python sidecar binary
```

The sidecar is resolved at runtime via:

```swift
Bundle.main.url(forAuxiliaryExecutable: "knowraa-sidecar")
```
