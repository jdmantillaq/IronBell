# IronBell: kettlebell training for iPhone

A native SwiftUI app for kettlebell workouts at home. It combines an adaptive daily coach with
CrossFit-style workout formats and only uses the equipment you have.

## Features

- **Daily coach session.** Each day it generates a session: warm-up → strength → WOD → core finisher.
  It's built from your goal, level, session length, equipment and recent training focus.
  Shuffle for a different session. After a workout, rate it *too easy / just right / too hard*
  and future volume adapts (±5% per rating).
- **CrossFit-style formats** with a guided timer:
  AMRAP, EMOM, For Time (with time cap), Tabata / intervals, and strength sets with rest timers.
  There are voice callouts, 3-2-1 beeps and haptics, and your music keeps playing (it's ducked, not stopped).
- **Home equipment.** Add each kettlebell you own (kg or lb). Two bells of the same weight unlock
  double-kettlebell moves. You can also add dumbbells, a pull-up bar, jump rope, box, bands, or
  space to run. Workouts swap in the best alternative for anything you don't have, and suggest which
  bell to use (light / medium / heavy).
- **20 built-in workouts**: swing tests, chippers, EMOMs, Tabatas, strength days, mobility,
  and a bodyweight-only option.
- **Exercise library** with 58 movements. Each has step-by-step instructions, coaching cues,
  common mistakes, muscles worked, and alternatives.
- **Progress**: day streak, weekly goal ring, charts of minutes, sessions and reps over 8 weeks,
  total volume, personal bests, and full history.

## Requirements

- Xcode 16 or later (the project uses Xcode 16's folder-synced project format)
- iOS 17 or later (SwiftUI, SwiftData, Observation, Swift Charts)

## Run it on your iPhone

1. Open `IronBell.xcodeproj` in Xcode.
2. Select the **IronBell** target → *Signing & Capabilities* → choose your **Team**.
   A free Apple ID works for personal devices. Change the bundle identifier if Xcode asks.
3. Plug in your iPhone (or pick a Simulator) and press **Run** (⌘R).
4. On the phone, the first time only: *Settings → General → VPN & Device Management* → trust your developer certificate.
   With a free account, the app must be re-installed from Xcode every 7 days.

If the project file gives you trouble, regenerate it with [XcodeGen](https://github.com/yonaskolb/XcodeGen):
`brew install xcodegen && xcodegen`.

## Project layout

```
IronBell/
  App/            App entry, root + tab navigation
  Models/         Equipment, Profile (persisted settings), Exercise, Workout, WorkoutLog (SwiftData)
  Data/           ExerciseLibrary (58 movements + substitution graph), WorkoutLibrary (20 workouts)
  Engine/         WorkoutResolver (gear adaptation, scaling, weight suggestions)
                  CoachGenerator (daily adaptive sessions)
                  WorkoutEngine (timer/state machine for all formats), CueManager (voice/beeps/haptics)
  Shared/         Theme + formatting helpers
  Views/          Onboarding, Today (Coach), Workouts, Player, Library, Progress, Profile
```

## Ideas for next steps

- Custom workout builder
- Apple Health / Apple Watch heart rate and calorie logging
- Exercise demo videos or animations
- Multi-week periodised programs (e.g. a 6-week swing program)
- Live Activity on the Lock Screen while training
