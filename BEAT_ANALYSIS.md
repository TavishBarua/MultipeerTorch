# Beat Detection Analysis for "WWE: The Vision"

## Song Characteristics

From Songstats:
- **BPM:** 112 (moderate tempo)
- **Beat interval:** 60/112 = **0.536 seconds**
- **Energy:** 97/100 (very high - lots of sound)
- **Instrumentalness:** 37/100 (has vocals)
- **Loudness:** -5 dB (quite loud)
- **Key:** D Minor
- **Genre:** WWE theme / Rock/Hip-hop hybrid

## Challenge for Beat Detection

This is a **complex mix**:
1. **Vocals** (Seth Rollins speaking/singing)
2. **Electric guitars** (mid-high frequencies)
3. **Drums/percussion** (where the beat is)
4. **Bass** (low frequencies)
5. **Production effects**

The problem: Our low-pass filter (200Hz) might be **too narrow** for this type of music.

## Expected Log Output

### What We'd See (Current Settings):

```
📊 Bass: 0.045, Avg: 0.042, Threshold: 0.082, StdDev: 0.015
📊 Bass: 0.052, Avg: 0.043, Threshold: 0.083, StdDev: 0.016
📊 Bass: 0.048, Avg: 0.044, Threshold: 0.084, StdDev: 0.015
```

**Problem:** Bass energy might be **too low** because:
- 200Hz filter is very tight
- Misses snare (200-400Hz)
- Misses kick attack (60-200Hz range but energy spreads higher)

### What We Need to See:

```
🎵 BEAT! Energy: 0.089, Avg: 0.065, Threshold: 0.121, Interval: 0.54s
💡 Flashing torch on beat!
🎵 BEAT! Energy: 0.092, Avg: 0.067, Threshold: 0.123, Interval: 0.53s
💡 Flashing torch on beat!
🎵 BEAT! Energy: 0.088, Avg: 0.068, Threshold: 0.124, Interval: 0.54s
💡 Flashing torch on beat!
```

**Target:** Regular intervals around **0.54 seconds** (112 BPM)

## Recommended Adjustments

### Option A: Widen Bass Filter (Recommended)

```swift
// Line 26 in AudioBeatDetector.swift
private let bassFilterAlpha: Float = 0.20 // was 0.12 (~300Hz cutoff instead of 200Hz)
```

**Why:** Captures more of the kick drum's full spectrum + snare hits

### Option B: Lower Threshold

```swift
// Line 19
private let beatThresholdMultiplier: Float = 1.5 // was 1.8
```

**Why:** Current threshold might be rejecting legitimate beats

### Option C: Both (Best for Rock/WWE Music)

```swift
private let bassFilterAlpha: Float = 0.18      // ~280Hz
private let beatThresholdMultiplier: Float = 1.6  // Moderate threshold
private let minAbsoluteEnergy: Float = 0.03    // was 0.04 (allow slightly quieter kicks)
```

## Debug Strategy

### Step 1: Check Bass Energy Levels
Look for this in logs:
```
📊 Bass: X.XXX, Avg: Y.YYY, Threshold: Z.ZZZ
```

**If Bass values are < 0.05:**
- Filter too tight (increase bassFilterAlpha to 0.18-0.20)

**If Bass values are 0.08-0.15:**
- Good range, but threshold too high (lower to 1.5-1.6)

### Step 2: Check for Beats
Look for:
```
🎵 BEAT! ... Interval: X.XXs
```

**Expected interval:** ~0.54 seconds (112 BPM)

**If you see:**
- No beats → Threshold too high OR filter too tight
- Irregular intervals (0.3s, 0.8s, 0.4s) → Still catching noise
- Regular ~0.54s → Perfect! ✅

### Step 3: Regularity Check
Look for:
```
⚠️ Skipping irregular beat (too random, not music)
```

**If you see this often:**
- Music rhythm detected but rejected as "irregular"
- Relax regularity check from 30% to 40%:

```swift
// Line 156
isRegular = stdDev < (avgInterval * 0.4) // was 0.3
```

## Expected Timeline

**At 0:00-0:05 (intro):**
- Building up, may not detect beats yet (need 1 second history)

**At 0:05-0:10 (beat drops):**
- Should start seeing regular `🎵 BEAT!` messages
- Interval should stabilize around 0.54s

**At 0:10+ (full song):**
- Consistent beat detection
- May miss some beats during vocal-heavy sections (expected)
- Should catch most kick/snare hits

## Music-Specific Tuning

### For WWE/Rock Themes:
```swift
bassFilterAlpha: 0.18-0.22        // Wider (200-350Hz)
beatThresholdMultiplier: 1.5-1.7  // Medium sensitivity
minAbsoluteEnergy: 0.03-0.04      // Standard
```

### For Pure Electronic (EDM):
```swift
bassFilterAlpha: 0.10-0.12        // Tight (150-200Hz)
beatThresholdMultiplier: 1.6-1.8  // Higher (cleaner signal)
minAbsoluteEnergy: 0.04-0.05      // Higher
```

### For Hip-Hop:
```swift
bassFilterAlpha: 0.15-0.18        // Medium (200-280Hz)
beatThresholdMultiplier: 1.5-1.6  // Medium
minAbsoluteEnergy: 0.03           // Lower (softer kicks)
```

## Next Steps

1. **Run the app with current settings** and share the console logs
2. I'll analyze the actual Bass/Threshold values
3. We'll adjust based on real data

**What to capture in logs:**
- First 20 seconds of the song
- Look for the pattern in `📊 Bass:` messages
- Count how many `🎵 BEAT!` messages you see
- Note any `⚠️ Skipping irregular` warnings

Then share those logs and I'll give you the exact parameters to tune!
