# Beat Sync Debugging Guide

## Issues Fixed

### 1. Torch Not Staying On ✅
**Problem:** In beat sync mode, torch was off, so brightness changes had no effect.

**Fix:** Now torch turns on at baseline brightness when entering beat sync mode:
```swift
// Keep torch on at baseline brightness for beat mode
try? await torchManager.turnOn(brightness: state.brightness)
```

### 2. First Beat Never Detected ✅
**Problem:** `maxBeatInterval` check rejected first beat (time since `.distantPast` is huge).

**Fix:** Special handling for first beat:
```swift
let isFirstBeat = lastBeatTime == .distantPast
let timingOK = isFirstBeat || (timeSinceLastBeat > minBeatInterval && timeSinceLastBeat < maxBeatInterval)
```

### 3. Added Debug Logging ✅
Now you can see what's happening in Xcode console:
- `🎵 BEAT!` - When a beat is detected
- `📊 Bass:` - Energy levels every 0.5 seconds
- `💡 Flashing torch on beat!` - When torch responds
- `⚠️ Beat detected but...` - If torch is off or wrong mode

---

## How to Test with Logging

### 1. Run from Xcode
- Connect your iPhone
- Press `Cmd + R` to run
- **Keep Xcode open** to see console logs

### 2. Open Console
In Xcode, show the debug console:
- `View` → `Debug Area` → `Activate Console`
- Or press `Cmd + Shift + Y`

### 3. Test Beat Sync
1. Turn on torch (big button)
2. Switch to "Beat Sync" mode
3. Grant microphone permission
4. Play music with strong bass

### 4. Watch Console Output

**If beats are detected correctly:**
```
📊 Bass: 0.045, Avg: 0.032, Threshold: 0.048
🎵 BEAT! Energy: 0.062, Threshold: 0.048, Time: 0.52
💡 Flashing torch on beat!
📊 Bass: 0.038, Avg: 0.033, Threshold: 0.049
🎵 BEAT! Energy: 0.058, Threshold: 0.049, Time: 0.48
💡 Flashing torch on beat!
```

**If NO beats detected:**
```
📊 Bass: 0.012, Avg: 0.011, Threshold: 0.016
📊 Bass: 0.013, Avg: 0.012, Threshold: 0.017
📊 Bass: 0.011, Avg: 0.012, Threshold: 0.017
```
→ Music too quiet OR no bass frequencies

**If beats detected but no flash:**
```
🎵 BEAT! Energy: 0.062, Threshold: 0.048, Time: 0.52
⚠️ Beat detected but torch off or wrong mode. On: false, Mode: beatSync
```
→ Torch turned off unexpectedly

---

## Troubleshooting

### Issue: "No logs appear"
**Cause:** Console filter might be active
**Fix:** In Xcode console, clear any filter text (top right search box)

### Issue: "Bass energy always low (< 0.02)"
**Causes:**
1. Music volume too low → Turn up to 70-80%
2. No bass in music → Try EDM/hip-hop
3. Microphone blocked → Remove case/hand

**Fix:** Increase volume, try different music

### Issue: "Threshold always higher than energy"
**Cause:** Adaptive threshold set too high
**Fix:** Lower threshold multiplier:
```swift
// In AudioBeatDetector.swift line 19
private let beatThresholdMultiplier: Float = 1.15 // was 1.35
```

### Issue: "Beats detected but torch doesn't flash"
**Causes:**
1. Torch turned off between mode activation and beat
2. Mode switched away from beatSync

**Check console for:**
```
⚠️ Beat detected but torch off or wrong mode
```

**Fix:** Ensure torch stays on, don't switch modes

### Issue: "Too many false positives (flashing on everything)"
**Cause:** Threshold too low
**Fix:** Increase threshold:
```swift
// In AudioBeatDetector.swift line 19
private let beatThresholdMultiplier: Float = 1.50 // was 1.35
```

---

## Expected Values

### Normal Music (Medium Volume):
- Bass energy: `0.02 - 0.08`
- Average: `0.025 - 0.04`
- Threshold: `0.034 - 0.06`
- Beat interval: `0.4 - 0.6s` (100-150 BPM)

### Quiet Music:
- Bass energy: `0.005 - 0.02`
- Threshold: `0.007 - 0.03`
- **May not detect beats** (need higher volume)

### Loud/Bass-Heavy Music:
- Bass energy: `0.05 - 0.15`
- Threshold: `0.07 - 0.22`
- Beat interval: `0.3 - 0.5s` (120-200 BPM)

---

## Quick Fixes Based on Logs

### Scenario 1: No 🎵 BEAT! messages
```
📊 Bass: 0.012, Avg: 0.011, Threshold: 0.016
📊 Bass: 0.013, Avg: 0.012, Threshold: 0.017
```
**Problem:** Energy never exceeds threshold
**Solutions:**
- Turn up music volume
- Use bass-heavy song
- Lower threshold (edit line 19 in AudioBeatDetector.swift)

### Scenario 2: 🎵 BEAT! but no 💡 flash
```
🎵 BEAT! Energy: 0.062, Threshold: 0.048, Time: 0.52
⚠️ Beat detected but torch off or wrong mode. On: false, Mode: beatSync
```
**Problem:** Torch turned off
**Solutions:**
- Check if torch turned off automatically (safety timeout?)
- Restart beat sync mode

### Scenario 3: Too many 🎵 BEAT! messages
```
🎵 BEAT! Energy: 0.062, Threshold: 0.048, Time: 0.27
🎵 BEAT! Energy: 0.058, Threshold: 0.047, Time: 0.31
🎵 BEAT! Energy: 0.055, Threshold: 0.046, Time: 0.29
```
**Problem:** Detecting every sound, not just beats
**Solutions:**
- Increase `beatThresholdMultiplier` to 1.5 or 1.6
- Increase `bassFilterAlpha` to 0.10 (more aggressive bass isolation)

---

## Removing Debug Logs (Later)

Once it's working, you can remove the print statements:

**In AudioBeatDetector.swift:**
- Remove line with `print("🎵 BEAT!...")`
- Remove `#if DEBUG` block

**In TorchViewModel.swift:**
- Remove `print("💡 Flashing...")`
- Remove `print("⚠️ Beat detected...")`

---

## Test Music Recommendations

**Best for Testing:**
- "Sandstorm" by Darude (obvious 140 BPM kick)
- "Levels" by Avicii (clear house beat)
- Any 4/4 electronic dance music

**Avoid for Testing:**
- Classical music (no steady beat)
- Acoustic/folk (weak bass)
- Talk radio/podcasts (no beats)

---

**Rebuild and run the app now - you'll see live debug output in Xcode console!**
