# SoundcheckPlayer

An iPhone, iPad and Mac app that plays a ShowRecorder Show's Stems back into the mixer over USB, each Stem to its matching USB return, so you can mix the band without the band.

- Name: SoundcheckPlayer, with bundle ID `dev.ericdahl.SoundcheckPlayer` (2026-12-01). "Virtual soundcheck" describes what it does, but isn't the name: VIRTUAL SOUNDCHECK is Yamaha's US trademark. An earlier App Store record named "Virtual Soundcheck" (`dev.ericdahl.VirtualSoundcheck`) is unused.
- Built on ericdahl-dev/ShowKit, and reads ShowRecorder's Shows through a shared App Group.
- On hold until ShowRecorder's Take playback (#1257) ships and the iPhone + XR18 test has been done. Scope and decisions are in ShowRecorder issue #531.

## Building

```bash
brew install xcodegen   # once
xcodegen generate
open SoundcheckPlayer.xcodeproj
```

The Xcode project, `App/Info.plist` and the entitlements file are generated from `project.yml` and aren't committed. CI builds the iOS Simulator and Mac apps, unsigned, on every pull request.


## Website

soundcheckplayer.app is in `website/`, a static Next.js page served by nginx. See `website/README.md`.
