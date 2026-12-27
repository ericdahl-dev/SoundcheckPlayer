# App Store listing (draft, with Eric's decisions of 2026-12-03)

A first draft of the App Store listing for SoundcheckPlayer, written against the code at v0.11.0 (`73ab780`). Nothing here has been entered in App Store Connect. The number after each heading is Apple's character limit. Every length-limited field was counted with a script on 2026-12-03, not by eye.

## Decided (Eric, 2026-12-03, relayed through the coordinating session showrecorder-ob2)

- **The subtitle is "Virtual Soundcheck"** (18 characters), chosen over "Play stems back into the mixer".
- **"virtual" stays in the keyword field.** The alternative field without it is dropped.
- **Privacy Policy URL:** https://soundcheckplayer.app/privacy
- **Support URL:** https://soundcheckplayer.app/support

- **"Virtual soundcheck" is the main phrase to target wherever allowed.** If App Review rejects the subtitle over the trademark, the [fallback set](#fallback-if-app-review-rejects-the-subtitle) applies.

Open questions 1, 2, 6 and 7 are marked decided below.

Rules this draft follows:

- **"Virtual soundcheck" is never the app's name or part of it** (see `CLAUDE.md`). It is the subtitle and a keyword, by Eric's decision above, and the description uses it once, in lower case, to describe what the app does. For context: VIRTUAL SOUNDCHECK is Yamaha's US trademark (reg. 3535630).
- **No price anywhere.** Pricing is undecided (#26).
- **No brand names** in the name, subtitle, promotional text or keywords, the same rule as ShowRecorder's listing (Guideline 2.3.7). ShowRecorder's keyword field has no mixer names, so there is no precedent for putting them in this one.
- **Only what the code does today.** What is partial or has no recorded real-hardware test is under [Kept out of the copy](#kept-out-of-the-copy), not in the listing text.

## Name (30)

| Option | Characters |
|---|---|
| **SoundcheckPlayer: Multitrack** (pick) | 28 |
| SoundcheckPlayer: Mixer Stems | 29 |
| SoundcheckPlayer | 16 |

**Pick: `SoundcheckPlayer: Multitrack`.** It adds "multitrack", the word the nearest apps on the store are named with, and follows "ShowRecorder: Mixer Multitrack".

## Subtitle (30)

| Option | Characters |
|---|---|
| **Virtual Soundcheck** (Eric's pick) | 18 |
| Play stems back into the mixer (not chosen) | 30 |
| Soundcheck without the band (not chosen) | 27 |
| Virtual soundcheck from stems (not chosen) | 29 |

**Pick: `Virtual Soundcheck`** (Eric, 2026-12-03). It is the phrase engineers use and search for, and it puts "virtual" and "soundcheck" in a searched field, as issue #1 (story 26) planned.

- **Context, not a blocker:** VIRTUAL SOUNDCHECK is Yamaha's US trademark (reg. 3535630). The phrase is kept out of the app's name; here it describes what the app does. If Yamaha or Apple ever objects, the subtitle can be changed with the next version.
- **What the subtitle no longer does:** it does not say how the app works, and "play", "stems" and "mixer" are no longer in a searched field. The promotional text and the first line of the description carry "play a multitrack back into your mixer" instead, and the first screenshot's caption is "Play your show back into the mixer" (Eric, 2026-12-03). See open question 15 for the keywords.
- 12 characters are unused. "Virtual Soundcheck, from stems" (30) would add "stems" to a searched field; that is part of open question 15, not a change made here.

## Promotional text (170)

| Option | Characters |
|---|---|
| **Play a multitrack back into your mixer over USB, each stem on its own channel, and mix the band without the band. ShowRecorder Takes or a folder of stems from any DAW.** (pick) | 167 |
| Last night's show, back on its own channels: play your stems from an iPhone, iPad or Mac into the mixer over USB, jump to a Marker and work on the mix with no band. | 164 |
| Learn the show on the way in: preview every stem on your phone, then plug into the mixer and play each one back on its own channel. Works with stems from any DAW. | 162 |
| Run a virtual soundcheck with no band on stage: play a multitrack back into your mixer over USB, each stem on its own channel. ShowRecorder Takes or stems from any DAW. (with the phrase; added 2026-12-03) | 168 |

**Pick: the first.** It leads with what the app does and tells people who don't use ShowRecorder that their DAW's stems play too. With "Virtual Soundcheck" as the subtitle, this is the first place on the page that says how the app works, so the pick matters more than it did.

**The variant with the phrase** (the fourth row, 168 characters) is written for the [fallback set](#fallback-if-app-review-rejects-the-subtitle), where the subtitle no longer says "virtual soundcheck". I recommend it for the primary set too: it says the same things as the first, and Eric's direction (2026-12-03) is to use the phrase wherever allowed. The gain is recognition by the reader only, since promotional text is not known to count in search, and the phrase then appears twice near the top of the page. The first row stays the pick until Eric says to switch.

It says "your mixer", never a model. The second option names the Mac: use it only if the Mac app ships with the iOS one (open question 5).

## Keywords (100)

```
soundcheck,virtual,player,playback,multi,track,usb,foh,live,sound,audio,band,church,worship,daw,wav
```

99 characters. Commas only, no spaces, no word twice, no brand names and no other app's name.

- **"virtual" stays** (Eric, 2026-12-03). For context, beside "soundcheck" it matches searches for the phrase Yamaha holds as a US trademark; the field is not public.
- **Observation: two words now repeat the subtitle.** Apple indexes the subtitle's words, so "virtual" and "soundcheck" in this field probably add nothing since the subtitle became "Virtual Soundcheck". That is 19 of the 99 characters. The field is left as it is; open question 15 suggests what the freed characters could hold.
- **"player" is in the field on purpose.** The name is one word, and Apple is not known to match a search for "player" to "SoundcheckPlayer". That is my judgment, not something Apple documents (open question 3).
- **Words the name and subtitle already hold, as Apple splits them:** "soundcheckplayer", "multitrack", "virtual", "soundcheck".
- **Left out on purpose:** "backing" and "tracks". People who search for a backing-track player want setlists and a click, which the app does not have (open question 12).
- No keyword volume data was available. The words come from the neighbors' listings and ShowRecorder's field; replace them when Apple Ads search-term data exists.

## Description (4000)

3414 characters. Written for a live-sound engineer: what it does first, then what you need. The first line uses "virtual soundcheck" as a plain description of the job (Eric, 2026-12-03: it is the main phrase to target wherever allowed). It is never the app's name, and nothing in the text suggests a link to Yamaha. Capitalized words (Stem, Take, Show, Marker) follow `GLOSSARY.md`, as ShowRecorder's listing does.

Run a virtual soundcheck from your iPhone, iPad or Mac: play a multitrack back into your mixer over USB, each Stem on its own channel. Mix the band without the band, with no DAW session to build.

Pick a Take recorded with ShowRecorder, or a folder of Stems exported from any DAW. SoundcheckPlayer sends each one to the USB return of its channel, so the mixer hears the show the way it was played.

SoundcheckPlayer only plays. It never records.

EVERY STEM ON ITS OWN CHANNEL
Each Stem plays on its own USB channel, and a stereo Stem on its pair. Channels with no Stem stay silent. A meter for every channel shows what is playing, with the Stem's name under it.

SHOWRECORDER TAKES, WITH MARKERS
Choose the folder ShowRecorder records to, on the device or on a USB drive. Its Shows and Takes are listed with their length, date and Markers. Jump from Marker to Marker to go straight to the song you want to work on. Give the app both of ShowRecorder's copies and a Take whose copy has gaps plays from the other one.

OR ANY FOLDER OF STEMS
A multitrack export from your DAW plays too: WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3 files, mono or stereo, at 44.1, 48, 88.2 or 96 kHz. Files are converted to your interface's sample rate as they play. A file named "01 Kick" goes to channel 1, and files without a number fill the next free channels. Change any file's channel, or leave a file out, at home the night before, with nothing plugged in. Your channels are saved with the folder.

SWITCHES AN X AIR MIXER FOR YOU
With a Behringer XR18 on the same network, SoundcheckPlayer offers to switch the channels it plays on to USB. It asks first and says which channels. Restore puts them back the way they were, and is offered again the next time you open the app if it was closed in between. The Mixer screen also sets single inputs to the preamp or to USB, and all USB trims to 0 dB. Restore covers those too. Preamp gain is shown and never changed.

ANY OTHER MIXER
With no mixer set up, the app lists the channels to set to USB on the mixer by hand, each with its Stem's name. If your interface has fewer outputs than the Stems need, it says which channels won't play.

PREP BEFORE THE GIG
Preview mixes every Stem to stereo on the phone's speaker or your headphones. Learn the songs and find your Markers on the way in, then plug in and soundcheck.

AT THE MIXER
Drag the playhead or tap the progress line to jump, or skip 10 seconds back and forward when there are no Markers. Playback keeps going with the screen locked, and pauses with a message if the interface is unplugged. Portrait or landscape, Dark or Sunlight for a bright stage. On a Mac, pick the output device in the toolbar.

WHAT YOU NEED
- An iPhone or iPad with iOS 26, or a Mac with macOS 26.
- A mixer or audio interface that takes multichannel audio over USB.
- Stems: a ShowRecorder Show, or a folder of audio files.
- To have the mixer switched for you: an XR18 on the same network.

PRIVACY
SoundcheckPlayer collects no data. Your audio stays where you keep it. The app talks to your mixer only on your local network. It writes one small file, SoundcheckPlayer.json, into a folder of Stems to remember your channels, and changes nothing else there.

SoundcheckPlayer is not affiliated with or endorsed by Behringer or Music Tribe. Behringer, X Air and XR18 are trademarks of their owners and are named only to describe compatibility.

### Where each claim comes from

| Claim | Source |
|---|---|
| Each Stem to its USB channel, stereo to its pair, silence elsewhere | `Packages/SoundcheckKit/Sources/Playback/PlaybackSession.swift`, #5 |
| ShowRecorder Shows and Takes with length, date and Markers; Marker jumps | `App/ContentView.swift` (`TakeRow`), `App/Player.swift`, #4, #37 |
| The other copy plays when one has gaps | `App/OtherCopyFolderSection.swift`, #46 |
| File formats and sample rates, converted as they play | `StemFolderScan.audioExtensions`, `Tests/PlaybackTests/StemFormatTests.swift`, `AudioFileStemReaderTests.swift` |
| Numbered files to their channel, the rest to free channels; edit or leave out; saved with the folder | `StemFolder/ChannelRules.swift`, `App/ChannelMappingScreen.swift`, ADR 0001 |
| Asks before switching, Restore, offered again at the next launch | `App/ContentView.swift` (`StartDialog`, `RestoreBanner`), `App/MixerRouting.swift`, `MixerSwitch/SwitchSession.swift`, #8 |
| Single inputs to preamp or USB, USB trims to 0 dB, gain never written | `App/MixerInputsSections.swift`, #76 |
| The hand-set list and "won't play" | `MixerSwitch/HandSetReturns.swift`, `PlayerLayout/MixerSheet.swift`, #9 |
| Preview to stereo | `Playback/PlaybackStatus.swift`, #39 |
| Drag, tap and 10-second skips | #75, #68 |
| Plays with the screen locked; pauses when the interface is unplugged | `project.yml` (`UIBackgroundModes: audio`), `App/Player.swift`, #6 |
| Dark and Sunlight; the Mac's output menu | `App/AppearanceStyle.swift`, `App/OutputMenu.swift`, #10 |
| An XR18 plays all 18 USB returns from an iPhone and switches its inputs | #13 (Eric, iPhone 17 Pro and XR18, 2026-12-01) |

### Kept out of the copy

- **MR18.** The app and the site name it beside the XR18 (same X Air driver), and it has now been run on a real MR18 (Eric, 2026-12-20; which device played into it was not recorded, so none is named). Until 2026-12-20 it had not been run on real hardware. The description still names only the XR18 (open question 4).
- **X32, M32 and WING.** The app has no switching for them. They would use the hand-set list like any other mixer, and I found no record of a real-hardware playback test, so no model is named.
- **iPad and Mac.** Both build in CI, and the release workflow uploads both to TestFlight. Real-hardware playback so far (Eric, 2026-12-03): the XR18 from an iPhone (#13) and the XR18 from a Mac. The iPad has not been run. The description names all three devices, as the site does: cut "or Mac" and the Mac lines if the Mac does not ship at the same time (open question 5).
- **Changing a ShowRecorder Take's channels.** ADR 0001 allows it, but the app offers "Edit channels" only on a folder of Stems.
- **"No playback while ShowRecorder is recording" and ShowRecorder's Shows appearing by themselves.** Not built (#7 is open). Today the operator chooses ShowRecorder's folder in Files.
- **VoiceOver.** The meters and controls have labels in code, but nobody has recorded a VoiceOver pass, so the description does not claim it.
- **Looping, playlists, a click, mixing in the app.** Not in the app.
- **Ratings, reviews, quotes, download counts.** There are none to quote.

## Fallback if App Review rejects the subtitle

**Use this set only if App Review rejects "Virtual Soundcheck" as the subtitle over the trademark** (Eric, 2026-12-03, relayed through showrecorder-ob2). The phrase leaves the subtitle and stays everywhere else it is allowed.

| Field | Fallback text | Characters |
|---|---|---|
| Name | SoundcheckPlayer: Multitrack (unchanged) | 28 / 30 |
| Subtitle | Play stems back into the mixer | 30 / 30 |
| Promotional text | Run a virtual soundcheck with no band on stage: play a multitrack back into your mixer over USB, each stem on its own channel. ShowRecorder Takes or stems from any DAW. | 168 / 170 |
| Keywords | `soundcheck,virtual,player,playback,multi,track,usb,foh,live,sound,audio,band,church,worship,daw,wav` | 99 / 100 |
| Description | unchanged: its first line already says "virtual soundcheck" | 3414 / 4000 |

- **The keyword field must hold both "virtual" and "soundcheck" in this set.** With this subtitle they are in no other searched field. If open question 15 (a) has been taken by then, put "soundcheck" back: the field above is the one to use, and "stems" and "mixer" come out again because the subtitle holds them.
- If App Review objects to the phrase in the description or the promotional text as well, that is a new question for Eric, not covered here.

## Categories

- **Primary: Music.** `project.yml` already sets `public.app-category.music`. ShowRecorder and every multitrack player I found are in Music, so it is where this audience browses.
- **Secondary: Utilities.** The mixer remote-control apps engineers already own (Mixing Station, for one) sit there, and the app is a tool for a job, not a way to listen to music. Productivity is the alternative; I see no engineer audience there.

## Screenshots

**The plan uses the 10 frames in [`screenshots/`](screenshots/README.md), all taken with the generated fixture "Saturday Show" and nothing else.** Captions are sentence case, no brand names. Each frame has an iPad twin in `ipad-13/` and a captioned copy in `captioned/`; the captions' one source is `screenshots/captions.json`, and `swift scripts/caption_screenshots.swift --test` checks that this table matches it.

| # | Image | Caption |
|---|---|---|
| 1 | `docs/app-store/screenshots/iphone-6.9/01-playing-into-mixer-dark.png` | Play your show back into the mixer |
| 2 | `docs/app-store/screenshots/iphone-6.9/02-take-list-mini-player-dark.png` | Pick a Take, with its Markers |
| 3 | `docs/app-store/screenshots/iphone-6.9/03-jump-to-song-dark.png` | Jump straight to the song |
| 4 | `docs/app-store/screenshots/iphone-6.9/04-preview-on-speaker-dark.png` | Prep on your phone before the gig |
| 5 | `docs/app-store/screenshots/iphone-6.9/05-playing-into-mixer-sunlight.png` | Sunlight for a bright stage |
| 6 | `docs/app-store/screenshots/iphone-6.9/06-take-list-mini-player-sunlight.png` | Keep browsing while it plays |
| 7 | `docs/app-store/screenshots/iphone-6.9/07-folder-of-stems-dark.png` | Stems from any DAW, on the channels you choose |
| 8 | `docs/app-store/screenshots/iphone-6.9/08-restore-banner-dark.png` | Restore puts the mixer back |
| 9 | `docs/app-store/screenshots/iphone-6.9/09-hand-set-list-dark.png` | Or set USB by hand, from a list |
| 10 | `docs/app-store/screenshots/iphone-6.9/10-switch-to-usb-dark.png` | Switches the mixer to USB for you |

All ten are 1320 × 2868 (iPhone 6.9") and 2064 × 2752 (iPad 13"), portrait, PNG with no alpha. They were taken in the Simulator from a Debug build; [the manifest](screenshots/README.md) says what each shows and how to take it again.

**Rejected, all for showing the Cambridge-MT test Stems** ("Scarlett": Drums, Percussion, Maracas, Cabasa, Elec Piano Pad), which are test material and can never ship or appear in marketing:

- `docs/screenshots/67/c-preview-folder-iphone-dark.png` and `c-preview-folder-iphone-sunlight.png`
- `docs/screenshots/67/d1-no-mixer-interface-iphone-dark.png` and `d1-no-mixer-interface-iphone-sunlight.png`
- `docs/screenshots/67/d2-mixer-sheet-hand-set-iphone-dark.png`
- `docs/screenshots/67/f-ipad-restore-pending-dark.png` and `f-ipad-restore-pending-sunlight.png`
- All of `docs/screenshots/67-band/`: `after-dark-iphone.png`, `after-sunlight-iphone.png`, `before-dark-iphone.png`, `before-sunlight-iphone.png` and `mockup-panel-c.png`

**What the rejections cost** was every shot of a folder of Stems, the hand-set list, Restore and the iPad. Frames 7 to 10 and the iPad set now cover them, from the fixture.

## App Preview (video)

**Recommendation: no preview for the first version** (open question 10). If one is made, 20 to 25 seconds, portrait, screen capture only. Apple allows only footage of the app itself, so the mixer cannot be filmed; text overlays carry the story. Check Apple's current size and length limits before recording.

1. **0-3 s.** The Take list of "Saturday Show". Overlay: "Last night's show."
2. **3-8 s.** Tap Take 2, press Play: 18 meters come up with their names. Overlay: "Every Stem back on its own channel."
3. **8-13 s.** Tap the "Song 1" Marker, then drag the playhead. Overlay: "Jump straight to the song."
4. **13-18 s.** The "Switch … to USB?" question, then the Restore banner. Overlay: "Switches the mixer for you. Restore puts it back."
5. **18-23 s.** A folder of Stems and "Edit channels". Overlay: "Or any folder of Stems from your DAW."
6. **End card.** The icon and "SoundcheckPlayer".

The sound has to be audio Eric has the right to publish. The fixture Takes or a band's recording with permission would do; the Cambridge-MT multitracks would not.

## Privacy label

**Finding: the app collects no data. The label is "Data Not Collected".** Checked by searching `App/`, `Packages/SoundcheckKit/` and ShowKit 0.3.0 for PostHog, analytics, telemetry, crash reporting, `URLSession`, web addresses, device and advertising identifiers, and StoreKit.

| Question | Answer | Where |
|---|---|---|
| Analytics or crash-reporting SDKs | None. The only packages are SoundcheckKit and ShowKit, and ShowKit has no dependencies. | `project.yml`, `Packages/SoundcheckKit/Package.swift`, ShowKit `Package.swift` |
| ShowKit's Telemetry module | Linked, because MixerLink depends on it, but never started. Nothing in the app creates a `Telemetry`, adds a sink or makes an install ID. | No match for "Telemetry" in `App/` or `Packages/`; ShowKit `Sources/Telemetry/Telemetry.swift` |
| Internet requests | None from the app's own code: no `URLSession`, no web address. The one request is Apple's store sheet for "Get ShowRecorder" (see Purchases). | search of `App/`, `Packages/` |
| Network use | UDP to the mixer on the local network only: OSC on port 10024 to the address the operator sets, and "Find mixers" asks each address on the current network. The Mac `network.server` entitlement only lets the app read the mixers' replies to Find mixers; it opens no listening service. | `App/MixerRouting.swift` (`xAirPort`, `findMixers`), `NSLocalNetworkUsageDescription` in `project.yml` |
| Identifiers | None. `UIDevice` is read only to choose the words "On My iPad" or "On My iPhone". | `App/ContentView.swift` (`showRecorderHint`, the welcome screen), `App/ShowLinkViews.swift` (`ShowLinkMessageView.showRecorderHint`, a Show link's note), `App/OtherCopyFolderSection.swift` (`footer`) |
| Stored on the device | The chosen folders (bookmarks), the mixer's address, a pending Restore, the appearance, the Mac's output and saved channels. All in UserDefaults; none leaves the device. | `App/ShowsLibrary.swift`, `App/MixerRouting.swift`, `App/AppearanceStyle.swift`, `App/MacOutputs.swift`, `StemFolder/ChannelMapping.swift` |
| Written to the user's files | `SoundcheckPlayer.json` in a folder of Stems. | ADR 0001 |
| Linked to identity, or used for tracking | Nothing is collected, so no to both. | |
| Purchases | No purchases. The "Get ShowRecorder" button (iOS only, shown when ShowRecorder isn't installed) shows ShowRecorder's App Store page in Apple's own `SKStoreProductViewController`: a tap only, and Apple's sheet makes Apple's requests, not the app. The app sends nothing, so the label stays "Data Not Collected". This changes if #26 adds a purchase. | the cross-link design note; `App/ShowRecorderButton.swift` |

What this does not cover, and what I could not tell:

- **Apple's own data.** Crash logs and usage that people share with developers through Apple, and TestFlight feedback, are collected by Apple and are not declared on the label.
- **The website is separate.** soundcheckplayer.app counts visits with PostHog (cookieless) and keeps beta sign-up emails on Buttondown (`website/lib/analytics.ts`, `website/lib/signup.ts`). That belongs in the privacy policy page, not on the app's label.
- **The label has to be checked again at each release.** If ShowRecorder's crash reports and usage are ever added here, the label changes to match ShowRecorder's.
- **There is no privacy manifest.** The repo has no `PrivacyInfo.xcprivacy`. The app reads and writes UserDefaults, which Apple wants declared with a reason, and ShowKit's Destinations module reads free disk space (ShowRecorder's manifest declares both). I could not tell from the code whether Apple has warned about it on the TestFlight uploads. This needs an app change, outside this document (open question 13).
- **The privacy policy page is on its way.** App Store Connect requires a privacy policy URL. Eric chose https://soundcheckplayer.app/privacy (2026-12-03); the page is being added in a separate PR and was not live when this was written. It should cover the app (collects nothing) and the site.

## URLs

Decided (Eric, 2026-12-03). The privacy and support pages are being added to the site in a separate PR and were not live when this was written: check that both load before entering them in App Store Connect.

- Marketing URL: https://soundcheckplayer.app
- Support URL: https://soundcheckplayer.app/support
- Privacy Policy URL: https://soundcheckplayer.app/privacy

## Localization candidates

**Judgment, not data: I have no downloads or search numbers per country.** The app's own text is English only (there is no string catalog), and ShowRecorder's listing is English only.

**Recommendation: English only at launch**, then metadata-only localization (name, subtitle, keywords, description, screenshot captions) in this order:

1. **German.** A large live-sound market, and home ground for the X Air mixers the app switches.
2. **Spanish (Mexico), then Spanish (Spain).** Church and band sound in Latin America and among US Spanish speakers. It is widely reported, though not documented by Apple, that the US store also searches the Spanish (Mexico) keyword field, which would give the US listing a second 100 characters.
3. **Portuguese (Brazil).** A large church-sound audience.
4. **French.**
5. **Japanese, last.** A strong pro-audio market, but Yamaha's home, so the trademark question needs the most care there.

A translated listing on an English-only app can disappoint, so each localized description should say the app is in English.

## Open questions for Eric

Each has my recommendation first.

1. **Subtitle.** **Decided (Eric, 2026-12-03): "Virtual Soundcheck".** Not chosen: "Play stems back into the mixer", "Soundcheck without the band", "Virtual soundcheck from stems".
2. **"virtual" in the keyword field.** **Decided (Eric, 2026-12-03): keep it.** The alternative field without it was removed.
3. **"player" in the keyword field, although the name contains it inside one word.** ("soundcheck" was part of this question; it is now a subtitle word, see question 15.)
   - (a) Keep it (recommended)
   - (b) Replace it with "rehearsal" to follow the no-repeat rule to the letter
4. **MR18 in the description.**
   - Note (Eric, 2026-12-20): SoundcheckPlayer has now been run on a real MR18, so option (a)'s condition is met. The device that played into it was not recorded. The description is unchanged; this is open again.
   - (a) Leave it out until someone has played into a real MR18 (recommended)
   - (b) Name it beside the XR18, as the app and the site do
5. **The Mac.**
   - Note (Eric, 2026-12-03): the Mac has now played into a real XR18; the iPad has not. The recommendation below was written before that and is open again.
   - (a) List iPhone and iPad first; cut "or Mac" and the Mac lines until the Mac has played into a mixer
   - (b) List all three at once, as drafted
6. **Privacy policy URL.** **Decided (Eric, 2026-12-03): (a)**, https://soundcheckplayer.app/privacy. The page is being added in a separate PR.
7. **Support URL.** **Decided (Eric, 2026-12-03): (a)**, https://soundcheckplayer.app/support. The page is being added in a separate PR.
8. **Screenshots: the interface and mixer names.**
   - (a) Take the set on a real iPhone and XR18, so the header reads the real interface (recommended)
   - (b) Take it in the Simulator with the fixture and accept "Preview interface (silent)"
   - (c) Give the Debug fake output a neutral name for screenshots (an app change)
9. **Frames that today exist only with the Cambridge-MT Stems** (a folder of Stems, hand-set list, Restore, iPad).
   - (a) Make a fixture folder of Stems with our own names and take them (recommended)
   - (b) Ship the 6 Take frames only
10. **App Preview video.**
    - (a) None for the first version (recommended)
    - (b) The shot list above with the fixture audio
    - (c) The shot list with a band's recording, with permission
11. **Secondary category.**
    - (a) Utilities (recommended)
    - (b) Productivity
    - (c) None
12. **Backing-track searches.**
    - (a) Stay out of them: no "backing" or "tracks" keywords (recommended)
    - (b) Add them and accept that some of those visitors want setlists and a click
13. **Privacy manifest.**
    - (a) Add `PrivacyInfo.xcprivacy` in its own PR before the first App Store submission (recommended)
    - (b) Check App Store Connect's emails for a warning first, then decide
14. **Localization.**
    - (a) English only at launch (recommended)
    - (b) Add German and Spanish (Mexico) metadata at launch
15. **Keyword characters that now repeat the subtitle** (new, 2026-12-03). "soundcheck" and "virtual" are subtitle words, so they are probably wasted in the keyword field, while "stems" and "mixer" are no longer in any searched field. Eric's decision keeps "virtual" in the field, so only "soundcheck" is in play here.
    - (a) Swap "soundcheck" for "stems" and "mixer": `virtual,player,playback,multi,track,usb,foh,live,sound,audio,band,church,worship,daw,wav,stems,mixer` (100 characters) (recommended)
    - (b) Leave the field as it is, in case Apple weighs a word that is in both fields more
    - (c) Do (a), and also lengthen the subtitle to "Virtual Soundcheck, from stems" (30) to put "stems" in a searched public field, then use its place in the keyword field for "rehearsal"

Price is not a question here: it is #26. When it is decided, the description may need a line about it, as ShowRecorder's has.
