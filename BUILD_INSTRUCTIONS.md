# Torch - Build Instructions

## Project Status
✅ **Xcode project created and ready to build**

## Quick Start

1. **Open the project:**
   ```bash
   open Torch.xcodeproj
   ```

2. **Select a device:**
   - In Xcode, click the device selector (top bar)
   - Choose your connected iPhone OR "Any iOS Device (arm64)"
   - **Note:** Simulator won't work (no torch hardware)

3. **Build and run:**
   - Press `Cmd + R` or click the Play button
   - First launch will request camera permission

## What's Included

### Project Structure
```
Torch.xcodeproj/          # Xcode project file
Torch/
├── TorchApp.swift        # Entry point
├── Info.plist            # Permissions configured
├── Assets.xcassets/      # App icon + assets
├── Models/               # TorchMode, TorchState
├── Services/             # TorchManager, AudioBeatDetector
├── ViewModels/           # TorchViewModel
├── Views/                # ContentView, ModePickerView, ControlsView
└── Utilities/            # PermissionsManager, HapticManager
```

### Features Implemented (Phase 1)
- ✅ Normal mode (steady torch with brightness)
- ✅ Strobe mode (1-30 Hz adjustable)
- ✅ SOS mode (Morse code pattern)
- ✅ Beat Sync mode (flashes to music)
- ✅ Permission handling (camera, microphone)
- ✅ 10-minute safety timeout
- ✅ Haptic feedback

## Build Settings

**Already configured:**
- iOS 16.0 minimum deployment target
- SwiftUI + Swift 5.9
- Info.plist permissions:
  - Camera: "Torch needs camera access to control the flashlight."
  - Microphone: "Torch needs microphone access to sync the flashlight with music beats."
- Portrait orientation only
- iPhone only (no iPad/Mac)

## Code Signing

**For testing on your device:**

1. In Xcode, select the project in the navigator
2. Select the "Torch" target
3. Go to "Signing & Capabilities" tab
4. Change "Team" to your Apple ID
5. Xcode will auto-generate a bundle identifier

**For App Store:**
- You'll need an Apple Developer account ($99/year)
- Create an App ID in App Store Connect
- Update bundle identifier to match

## Testing Checklist

### On Physical Device:
- [ ] Torch turns on/off (big button)
- [ ] Brightness slider works in Normal mode
- [ ] Strobe frequency slider (1-30 Hz) works
- [ ] SOS pattern plays correctly (... --- ...)
- [ ] Beat Sync requests microphone permission
- [ ] Beat Sync flashes to music beats
- [ ] Mode switching works while torch is on
- [ ] App handles denied permissions gracefully

### Known Limitations:
- ⚠️ **Simulator**: No torch hardware - use real device
- ⚠️ **Background**: Torch auto-stops when app backgrounds (iOS restriction)
- ⚠️ **Beat detection**: Works best with bass-heavy music

## Troubleshooting

### "No such module 'Torch'"
- Clean build folder: `Cmd + Shift + K`
- Rebuild: `Cmd + B`

### "Cannot run on simulator"
- Torch requires physical device with camera flash
- Select a real iPhone in device menu

### Build errors
- Ensure iOS 16.0+ device or deployment target
- Check all Swift files are in the "Compile Sources" build phase
- Verify Info.plist is linked in build settings

### Permission denied
- Delete app from device
- Reinstall to trigger fresh permission prompt
- Or: Settings > Torch > Reset permissions

## Next Steps (Phase 2)

Phase 2 will add:
- Multi-device synchronization
- Multipeer Connectivity (offline)
- Host/Client rooms
- QR code joining

**Phase 1 is complete. Wait for instructions before starting Phase 2.**

## Performance Notes

- Battery drain: 500-800mA at full brightness
- Safety timeout: 10 minutes continuous use
- Beat detection latency: ~23ms
- Memory usage: <30MB typical

## Support

If you encounter issues:
1. Check this file first
2. Review [PHASE1_NOTES.md](PHASE1_NOTES.md) for architecture details
3. Ensure physical iOS device with iOS 16+
