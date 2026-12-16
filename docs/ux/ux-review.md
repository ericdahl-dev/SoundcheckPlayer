# First-time-user UX review, 2026-12-04

A pass over SoundcheckPlayer as someone who has never opened it, to find what would confuse, slow down or mislead a
first-time user running a virtual soundcheck, and to fix what can be fixed safely. The Tier 3 proposals are in
[ux-proposals.md](ux-proposals.md). Screenshots are in [`screenshots/before`](screenshots/before) and
[`screenshots/after`](screenshots/after), under the same file names where a fix changed the screen.

## How it was run

- **Persona.** A band's FOH engineer, who also plays in the band. Has a DAW Stems export and a ShowRecorder Take, owns
  an XR18, and has never opened the app. No docs, no website, no support chat.
- **Builds.** Debug builds of `main` at 8e2458c (before) and of branch `ux-pass/2026-12-04` (after), for the iOS
  Simulator (iPhone 17 and iPad Pro 13-inch (M5), iOS 27.2) and for this Mac (macOS, run directly).
- **Data.** Only the generated fixture: `docs/app-store/fixture/Saturday Show Stems` (a Folder of Stems) and a
  ShowRecorder Show written by `scripts/make_fixture.py take` ("Saturday Show", Take 1 and Take 2 with Markers). In
  the Simulator they were put in On My iPhone (On My iPad) as "Saturday Show Stems" and "ShowRecorder/Shows", and
  picked through the Files picker as a user would.
- **Audio.** `-previewOutputs 18 -previewInterfaceName X18/XR18` stands in for an XR18 on USB: a silent fake interface
  with 18 outputs, so every meter moves. The phone-speaker case used `-previewOutputs 2`. No real audio interface.
- **Mixer.** ShowRecorder's mixer simulator, `tools/mixer-sim/mixer_sim.py --scene scenes/xr18-band.json --bind
  127.0.0.1`, typed into the app as 127.0.0.1. Its log was read after each step to see what the app sent. The full
  flow (switch, play, pause, Restore, Restore with the mixer gone, relaunch with a switch pending) ran against it.
  **Find mixers was never pressed**: it scans the LAN, where the test XR18 is off limits.
- **First run.** The app was uninstalled and installed again before each persona run, so it started with no folder,
  no mixer and nothing pending. On the Mac the app's own preferences were saved before and put back after.
- **Observed** means the step was run and screenshotted; **from code** means it was read in the source, not run.
  Everything observed was observed in the Simulator or the Mac app with a fake interface and the mixer simulator,
  never on a real iPhone or a real XR18.

## Walkthrough (iPhone, then iPad and Mac)

Each step: what the persona expects, then what happened.

| # | Step | Expected | Happened | Shot |
|---|---|---|---|---|
| 1 | Open the app | Something saying what it does and where to start | "Where are your Stems?", what the app does, Choose folder, how the picker works. Clear. | `iphone-01-first-launch` |
| 2 | Choose folder | The Files picker, at my files | Opens on Recents, empty ("No Recents"); Browse has to be found (UX-30) | `iphone-02-picker` |
| 3 | Browse, open "Saturday Show Stems", Open | Files grayed, Open works | As the app's hint said | `iphone-03-browse`, `iphone-04-in-stems-folder` |
| 4 | Look at the list | My Stems | "Stems" › "Saturday Show Stems, 10 Stems"; the toolbar's "Folder" doesn't say what it does (UX-22) | `iphone-05-library-stems` |
| 5 | Open the folder | Each Stem on its channel, ready | Names, but no meters and no channel numbers before Play (UX-12); clock "0:00 of 0:00" (UX-18) | `iphone-06-player-folder` |
| 6 | Play, no mixer set up | Sound at the desk, or a prompt to set up the mixer | Plays at once; orange "Set USB by hand" chip; meters move | `iphone-07-folder-playing-no-mixer` |
| 7 | Tap "Set USB by hand" | What to do | The Mixer sheet: channels to set to USB, then "Set up the mixer below" twice (UX-20), "AD" unexplained (UX-19), an "Address" field (UX-15), "Use the XR18's own Wi-Fi" (UX-16) | `iphone-08-mixer-sheet-hand-set` |
| 8 | Type 127.0.0.1 | It connects when I'm done | Letter keyboard (UX-17); the mixer is read on every keystroke, "Couldn't reach the mixer at 127.0." while typing, the sections above jump away (UX-06) | `iphone-09-address-typed` |
| 9 | Finish typing | The mixer's inputs | 16 inputs and Aux with AD/USB switches, the mixer's names: channel 4 is "Tom", 5-6 "OH L/R", 7 "Bass DI" (UX-05) | `iphone-10-address-full` |
| 10 | Done, then Play again | Now it switches the mixer | The folder was still loaded: Play resumed, never asked; chip "Not switched" (UX-04) | `iphone-11-after-mixer-setup-playing`, `iphone-12-play-at-end` |
| 11 | Change folder to ShowRecorder | My Show | "ShowRecorder Shows › Saturday Show" and "Also use ShowRecorder's Drive folder" with a footer that is hard to parse (UX-23) | `iphone-16-library-shows` |
| 12 | Open Take 2 | The Take's channels, Markers | Names in Mixer colors, Markers, "of 2:40". Good. | `iphone-17-take-list`, `iphone-18-take-player-ready` |
| 13 | Play | Asked before the mixer is touched | "Switch Channels 1-12 to USB?" with "Switch and play" and "Play without switching". No visible Cancel (UX-07); no word on how to undo (UX-11); no Stem names (UX-05). Nothing sent yet (sim log). | `iphone-19-switch-question` |
| 14 | Switch and play | Channels 1-12 on USB, playing | 12 `/ch/NN/preamp/rtnsw 1` writes, chip "1-12 on USB", meters move | `iphone-20-switched-playing` |
| 15 | Pause | A way back | Banner "Channels 1-12 are still playing from USB." while paused (UX-10), Restore and a "…" menu | `iphone-21-paused-restore-banner` |
| 16 | Restore | Told it worked | 12 `rtnsw 0` writes; the banner vanishes and the chip reads "Not switched": no confirmation (UX-09). The confirmation is only in Settings › Mixer › Last switch. | `iphone-22-after-restore`, `iphone-32-settings-mixer` |
| 17 | Play again | Soundcheck continues | Resumes without switching: meters full, nothing reaches the channels (UX-03) | `iphone-23-play-after-restore` |
| 18 | Take 1, Play, tap outside the question | Cancel | Nothing sent, nothing played. Works, but undiscoverable (UX-07) | `iphone-25-take1-question`, `iphone-26-after-cancel` |
| 19 | Switch, then quit the app and open it again | Reminded to put the mixer back | Banner on the first screen: "Channels 1-12 are still playing from USB." with nothing playing (UX-10) | `iphone-27-relaunch-pending` |
| 20 | Mixer gone (sim `drop`), Restore | An error I can act on | "Couldn't reach the mixer at 127.0.0.1. Join its network, then press Restore again." Clear. | `iphone-28-restore-unreachable` |
| 21 | "…" on the banner | More options | One item, "I put them back myself", that forgets the switch at a tap (UX-02, UX-27) | `iphone-29-more-menu` |
| 22 | Mixer back (`resume`), Restore | Done | Restored; banner gone, no confirmation (UX-09) | `iphone-30-restored-on-list` |
| 23 | Choose "On My iPhone" itself (Stems and ShowRecorder inside) | Both | Only the Stems; the Show is silently missing (UX-08) | `iphone-33-library-root-both` |
| 24 | Folder › Channels | Which Stem plays where | "4 OH", "5 OH" with no sides (UX-24); Edit channels below the fold (UX-14) | `iphone-34-channels-sheet-folder` |
| 25 | Edit channels | Fix a channel | "05 Bass.flac" on 6 with no reason (UX-25); the menu doesn't mark the current channel (UX-26) | `iphone-35-edit-channels`, `iphone-36-channel-menu` |
| 26 | Phone speaker (2 outputs), mixer set, Play | Preview on the phone | Asks "Switch Channels 1-12 to USB?" though nothing can reach the mixer (UX-01). "Play without switching" gives the preview. | `iphone-37-speaker-play`, `iphone-38-speaker-playing` |
| 27 | iPhone held sideways, first screen | The welcome | Each sentence cut to one line with "…" (UX-38) | `iphone-40-first-launch-landscape` |
| 28 | iPad: the same flow | iPad-sized | The iPhone layout stretched (UX-31); yellow names faint in light mode (UX-32); otherwise as the iPhone | `ipad-01` to `ipad-07` |
| 29 | Mac: open the app | A window | No window until File › New Window (UX-29) | (none: nothing to capture) |
| 30 | Mac: open the folder, Play | Meters | At the default 900 × 450 window the meters have no height; names sit on the numbers (UX-13). The Output menu isn't on the player (UX-28). | `mac-04-player-folder`, `mac-05-folder-playing` |

## Findings

Severity: **Blocker** could leave a mixer misrouted before a live show; **High** blocks or misleads the soundcheck
itself; **Medium** confuses or slows a first-time user; **Low** is friction. Tier: 1 fixed directly, 2 fixed and
flagged for review, 3 proposed only ([ux-proposals.md](ux-proposals.md)).

| ID | Severity | Tier | Where | Finding | Why it matters to a first-time user | How | Status |
|---|---|---|---|---|---|---|---|
| UX-01 | Blocker | 3 | Start flow, all | With a mixer set and the phone on its own speaker (2 outputs), Play still offers "Switch and play" | Switching mutes the band's live inputs on 1-12 while nothing feeds the USB returns | observed | proposed |
| UX-02 | Blocker | 3 | Restore banner | "I put them back myself" forgets the pending switch at one tap, with no confirmation or read-back | A slip leaves channels on USB with no Restore offered before the show | from code (menu observed) | fixed (#165) |
| UX-03 | High | 3 | Player | After Restore, Play resumes without offering the switch | The meters move but the desk hears nothing; only a quiet chip hints why | observed | proposed |
| UX-04 | High | 3 | Player, Mixer sheet | A mixer set up after an item loaded is never offered the switch for it | The natural fix-it path (set up the mixer, press Play) does nothing | observed | proposed |
| UX-05 | High | 3 | Switch question, Channels | Stem names are never compared with the mixer's channel names; the question shows numbers only | "OH" plays on the mixer's "Tom" channel unnoticed; the soundcheck EQs the wrong source | observed | proposed |
| UX-06 | Medium | 3 | Mixer sheet | The mixer is read at every keystroke of the address; errors and a layout jump while typing | Reads go to half-typed addresses, the field moves under the finger, an error shows before you finish | observed | proposed |
| UX-07 | Medium | 3 | Switch question | No visible Cancel on iOS 26 (tap outside) | Both visible buttons start playback; backing out isn't obvious | observed | proposed |
| UX-08 | Medium | 3 | Library | A folder holding Stems and ShowRecorder's folder lists only the Stems | The Show looks lost, with no hint where it went | observed | proposed |
| UX-09 | Medium | 2 | Restore banner | A Restore that worked shows no confirmation where it was pressed | The user can't tell whether the mixer is back before the show | observed | fixed-needs-review |
| UX-10 | Medium | 1 | Restore banner | "Channels 1-12 are still playing from USB." while nothing plays | Reads as wrong, so the warning is doubted | observed | fixed |
| UX-11 | Medium | 1 | Switch question | "Until you restore them" doesn't say how | The user agrees to change the desk without knowing the way back | observed | fixed |
| UX-12 | Medium | 1 | Player (folder) | No lanes or channel numbers before Play for a Folder of Stems | Can't check or pre-set the channels before making sound | observed | fixed |
| UX-13 | Medium | 2 | Mac player | At the default 900 × 450 window the meters have no height | The main thing on screen is missing on first open | observed | fixed-needs-review |
| UX-14 | Medium | 2 | Channels sheet | Edit channels is below the fold, and nothing else leads to it | A wrong channel looks unfixable | observed | fixed-needs-review |
| UX-15 | Medium | 1 | Mixer address | The field is labeled "Address" only | The user doesn't know an IP address goes there, or its form | observed | fixed |
| UX-16 | Low | 1 | Mixer address | "Use the XR18's own Wi-Fi (192.168.1.1)" reads as joining a network | It only fills in the address | observed | fixed |
| UX-17 | Low | 2 | Mixer address (iOS) | Letter keyboard for an IP address | Extra steps for every digit | observed | fixed-needs-review |
| UX-18 | Low | 1 | Player (folder) | "0:00 of 0:00" before a folder loads | Looks empty or broken | observed | fixed |
| UX-19 | Low | 1 | Mixer sheet | "AD" never explained | The AD/USB switch is the key control and its terms are the mixer's jargon | observed | fixed |
| UX-20 | Low | 1 | Mixer sheet | "Set up the mixer below" said twice | Repetition hides which line matters | observed | fixed |
| UX-21 | Low | 1 | Mixer heading (beta builds) | "Mixer (X-Air; X32 and M32 in testing)" | Users know "XR18", not the family name | observed | fixed |
| UX-22 | Low | 1 | Library toolbar | "Folder" button | Doesn't say it changes the folder | observed | fixed |
| UX-23 | Low | 1 | Library | Second folder's footer: "A Take whose Device copy has Gaps then plays from the Drive copy." | "Then" dangles; "Gaps" unexplained; not said to be optional | observed | fixed |
| UX-24 | Low | 1 | Channels sheet | A stereo Stem listed twice with the same name | Looks like a duplicate | observed | fixed |
| UX-25 | Low | 1 | Edit channels | "05 Bass.flac" on channel 6 with no reason | Looks like a bug | observed | fixed |
| UX-26 | Low | 1 | Edit channels menu | The current channel isn't marked | Hard to see what's chosen before changing it | observed | fixed |
| UX-27 | Low | 1 | Restore banner menu | "I put them back myself" doesn't say it sends nothing | Can be taken for a second Restore | observed | fixed |
| UX-28 | Low | 2 | Mac player | The Output menu is only on the list | Can't see or change where it plays from the player | observed | fixed-needs-review |
| UX-29 | Low | 2 | Mac launch | The app opened with no window (twice, launched from Terminal and with `open`) | Looks like it didn't start | observed | won't fix: cause not found in this pass; needs a repro on a clean Mac account |
| UX-30 | Low | 2 | Folder picker | The picker opens on an empty Recents | One more step to find Browse | observed | won't fix: the system picker; with no folder remembered there is no start to give it |
| UX-31 | Low | 2 | iPad | The iPhone's stacked navigation, stretched | Wasted space, more taps | observed | proposed (a navigation change, past this pass's smallest-change rule) |
| UX-32 | Low | 3 | iPad, System light | Yellow names faint on white | Hard to read names in daylight | observed | proposed (ShowKit) |
| UX-33 | Low | 2 | Player header | "Paused" after playing to the end | Looks stuck rather than finished | observed | won't fix: needs a finished state from the playback controller, a follow-up |
| UX-34 | Low | 3 | Settings › Mixer | No sign the address reaches a mixer | Errors surface only later, at Play | observed | proposed |
| UX-35 | Low | 2 | Edit channels | "Pick channels 1 to 32" while an 18-output XR18 is the interface (nothing loaded) | Offers channels the XR18 can't play | from code (footer observed) | won't fix: the output count is known only once something plays |
| UX-36 | Low | 2 | Mini player | Keeps leading to a folder no longer chosen | Mildly confusing; it still works | observed | won't fix: it leads back to what is loaded, as designed (#67) |
| UX-37 | Low | 1 | iPhone landscape player | Jump buttons have no captions | Marker vs skip is by icon only | observed | won't fix: no room; VoiceOver labels exist |
| UX-38 | Medium | 1 | First screen, iPhone landscape | Every sentence cut to one line with "…" | The first thing a new user reads is unreadable | observed | fixed |
| UX-39 | Low | 1 | Website | The website's guide and screenshot alt text quote strings this pass changes (the banner, the switch detail, the Wi-Fi button, the beta heading) | The guide will read differently from the app | from code | won't fix here (website owned elsewhere) |

**Counts.** 39 findings: 2 Blocker, 3 High, 11 Medium, 23 Low. Tier 1: 18, Tier 2: 11, Tier 3: 10. Status: 16 fixed,
5 fixed-needs-review, 11 proposed, 7 won't fix.

**Blockers.** UX-01 and UX-02, both Tier 3. UX-01: proposed, not changed. UX-02: fixed (#165), it asks first.

## Glossary audit

Checked against [GLOSSARY.md](../../GLOSSARY.md). This repo has no spelling or vocabulary check in CI (ShowRecorder's
`verify.sh` checks don't run here); every changed string keeps the glossary's terms.

| Term | Glossary | What the app says | Verdict |
|---|---|---|---|
| Take | One recording in a Show | "Take 2", "Saturday Show · Take 2" | Consistent |
| Stem | One channel's audio file | "10 Stems", "All 10 Stems mixed to stereo" | Consistent. The section header "Stems" lists Folders of Stems, not Stems; acceptable as a heading |
| Show | One event | "ShowRecorder Shows", "Saturday Show" | Consistent |
| Marker | A named point | "Markers", "Marker" captions, "No Markers" | Consistent |
| Folder of Stems | A DAW's folder | Never named in the UI; listed under "Stems", buttons say "folder" | Fine for users; the glossary term stays internal |
| Mixer | The desk | Capitalized in headings ("Mixer" sheet), lower case in sentences ("No mixer", "the mixer") | Consistent pattern; kept |
| Audio interface | The USB device | "Press Play to open the audio interface", "the interface's 18 outputs" | Consistent |
| USB Channel / USB return | Glossary: USB Channel (ShowRecorder) | "USB return(s)" in the Mixer sheet copy, "on USB" in chips and banner, "channels" in the question | Mixed but readable; the user-facing words are "channel" and "USB". No rename in this pass |
| Source / inputs / AD | Source: what feeds a USB Channel | "Inputs" (Mixer sheet), "AD"/"USB" switches, "back on their inputs" after Restore | AD is now explained (UX-19). "Inputs" means the channel's own source throughout; kept |
| Restore | Putting the inputs back | "Restore" button, "until you press Restore" (UX-11), "back on their inputs" | Consistent |
| Device copy, Drive copy, Gap | ShowRecorder Copies | Second-folder footer | Kept; "Gaps" now glossed as "missing audio" (UX-23) |
| Preview | The stereo prep mix | "Preview on/off", "All 10 Stems mixed to stereo, for prep" | Consistent |
| Sunlight | Appearance | "System / Dark / Sunlight" | Consistent |
| Switch | Putting inputs on USB | "Switch Channels 1-12 to USB?", "Not switched", "Last switch" | Consistent |

No term was renamed, so nothing had to change across platforms; every changed string is shared by iPhone, iPad and Mac
except UX-17 (iOS keyboard) and UX-13 and UX-28 (Mac).

## Quick wins (all done in this pass)

UX-10, UX-11, UX-15, UX-16, UX-18, UX-19, UX-20, UX-21, UX-22, UX-23, UX-24, UX-25, UX-26 and UX-27 are wording or
label changes of a line or two each; UX-12 and UX-38 are one-modifier layout fixes. The highest-value change not done
here is UX-01 (Tier 3).

## Verification

- Package tests: 358 tests in 51 suites pass before and after (`swift test` in `Packages/SoundcheckKit`). The two
  wording changes in the package were test first: X32SwitchTests failed with 2 issues and OtherCopyFolderWordingTests
  with 6, then both passed.
- Builds: Debug, iOS Simulator and macOS, both succeed. The project has no UI tests and one preview (ContentView), which
  builds.
- After screenshots were taken on a fresh install, re-running the same flow: iPhone (UX-09 to UX-12, UX-14 to UX-27,
  UX-38), iPad (UX-09 to UX-12, UX-14, UX-18, UX-22, UX-24) and Mac (UX-12, UX-13, UX-18, UX-22, UX-28). On the Mac the
  Mixer-sheet and Restore fixes (shared code) were checked from code, not run. The mixer simulator's log shows the same
  12 writes for Switch and play and for Restore before and after.
- Not checked: a real iPhone, a real XR18 or X32, VoiceOver end to end (labels were read in code), Dynamic Type sizes,
  the X32 block switch (`x32-band.json` wasn't run).
