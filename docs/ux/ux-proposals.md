# UX proposals (Tier 3: not implemented)

From the first-time-user pass of 2026-12-04 ([ux-review.md](ux-review.md)). Each change below would alter what is
sent to the mixer or when, the file-to-channel rules, the data model or shared code, so this pass only proposes it.
Done since: UX-01 (#164) and UX-02 (#165, the confirmation without the read-back).
Ranked by severity, blockers first. "Observed" means it was run in the Simulator against ShowRecorder's mixer
simulator (`tools/mixer-sim`, `xr18-band.json`, on 127.0.0.1); "from code" means it was read, not run.

## 1. UX-01 (Blocker, observed): the switch is offered when the Stems can't reach the mixer

**Problem.** With a mixer address set and the iPhone playing to its own speaker (2 outputs, no USB link to the
mixer), Play still asks "Switch Channels 1-12 to USB?". "Switch and play" would put channels 1-12 on their USB
returns while nothing feeds them: the band's live inputs on those channels go silent, at the desk, from someone
prepping on a phone. The start flow plans the switch before the interface is opened, so it doesn't know the output
count yet (`StartFlow.play` is called with `outputs: nil`).

**Proposed change.** Open the interface (or read its output count) before planning, and don't offer the switch on 2
outputs or fewer, the same rule `HandSetReturns` already uses for the hand-set list. Say instead: "This iPhone isn't
connected to the mixer over USB, so nothing will be switched." Keep "Play without switching" as the only action.

**Risk.** Changes when the switch prompt fires and what can be sent. A USB interface whose output count is read late
or wrong could hide a switch the operator needed; test with the XR18 on a real iPhone and on the Mac, and with an
interface plugged in after the screen opened.

## 2. UX-02 (Blocker, from code; the menu was observed): "I put them back myself" forgets the switch in one tap

**Problem.** The Restore banner's "More" menu has one item that clears the pending switch at once, with no
confirmation and no read of the mixer. A mistaken tap leaves channels on USB with no Restore offered anywhere, which
can carry into the show. (UX-27 made its label say it sends nothing; that doesn't stop a slip.)

**Proposed change.** Confirm first ("Forget the switch? SoundcheckPlayer won't put channels 1-12 back."), or, better,
read the mixer and forget only when the inputs read back as they were (offer Restore again otherwise).

**Risk.** Touches Restore/PendingSwitch. A read-back adds a network round-trip and an unreachable mixer case; the
confirmation alone is low risk.

## 3. UX-03 (High, observed): Play after Restore plays without switching again

**Problem.** After Restore, the Take is still loaded, so Play only resumes. Nothing asks to switch, the meters move as
if the Stems reach the channels, and only a quiet "Not switched" chip hints that the mixer hears none of it. A user
who restores between songs and presses Play gets silence at the desk.

**Proposed change.** When the loaded item has no pending switch and a mixer is set up, Play goes through the start
flow again (read, ask, switch) instead of resuming silently; or the "Not switched" chip turns to a warning with a
"Switch to USB" action.

**Risk.** Changes when the switch prompt fires. Must not ask again while a switch is still pending, and must keep
"Play without switching" honored for the rest of that play.

## 4. UX-04 (High, observed): a mixer set up after loading is never offered the switch

**Problem.** A first-time user presses Play, sees "Set USB by hand", sets up the mixer in the Mixer sheet and presses
Play again: the item resumes, "Not switched", and the switch is never offered for it (leaving and coming back doesn't
help while it stays loaded). The only way to switch is the Mixer sheet's per-input switches or "All to USB", which
switches all 17 inputs, not the 12 that play.

**Proposed change.** The same as UX-03: Play on a loaded item with a mixer and no pending switch goes through the start
flow. Alternatively, closing the Mixer sheet after an address was entered offers the switch for what's loaded.

**Risk.** As UX-03.

## 5. UX-05 (High, observed): Stems are never checked against the mixer's channel names

**Problem.** The folder's "04 OH.flac" (stereo) plays on USB 4-5; on the simulator's XR18, channel 4 is "Tom" and 6 is
"OH R". The app reads the mixer's names (the Mixer sheet lists them) but never compares, and the switch question lists
only numbers ("Switch Channels 1-12 to USB?"). A soundcheck then EQs the Tom channel with overhead audio, and the
mismatch is easy to miss before a show.

**Proposed change.** When the mixer's names are read, show them next to the Stems in the switch question or the
Channels sheet ("4 OH, on mixer channel 4 'Tom'"), and flag rows whose names don't resemble each other. For a Folder
of Stems, offer Edit channels from that warning.

**Risk.** Adds reads before the question (more time before Play), and a name-similarity rule that will be wrong
sometimes (DAW names rarely match scribble strips exactly). The question's wording and timing change.

## 6. UX-06 (Medium, observed): the address is used while it is still being typed

**Problem.** The Mixer sheet reads the mixer on every keystroke of the address (`task(id: routing.address)`). While
typing "127.0.0.1" it said "Couldn't reach the mixer at 127.0." and the sections above the field disappeared after
the first character, moving the field under the finger. On a LAN, typing 192.168.1.146 sends read requests to
192.168.1.1 and 192.168.1.14 on the way.

**Proposed change.** Use the address when editing ends (Return or leaving the field), or after a pause, and keep the
hand-set list until an address is confirmed.

**Risk.** Changes when reads are sent; the session's host is set from the address's `didSet`, so the change belongs in
MixerRouting, on the mixer-control path.

## 7. UX-07 (Medium, observed): the switch question has no visible Cancel

**Problem.** On iOS 26 the confirmation dialog draws as a popover with "Switch and play" and "Play without switching"
only; Cancel is a tap outside, which a first-time user may not know. The two visible buttons both start playback.

**Proposed change.** Present the question as an alert (or sheet) with a visible Cancel.

**Risk.** It is the routing confirmation; the dismissal path must still call `flow.cancel()` and send nothing.

## 8. UX-08 (Medium, observed): a folder holding both Stems and ShowRecorder's folder shows only the Stems

**Problem.** Choosing "On My iPhone", which held "Saturday Show Stems" and "ShowRecorder/Shows", listed only the
Stems. The Show was silently missing, with no hint to pick ShowRecorder's folder.

**Proposed change.** Look one level deeper for ShowRecorder's `Shows` folder (or a folder named ShowRecorder), or say
"ShowRecorder's Shows are in a folder inside this one: choose ShowRecorder".

**Risk.** Changes the folder scan rules (ShowRecorderFolder/StemFolderScan); deeper scans are slower on a Drive.

## 9. UX-34 (Low, observed): Settings › Mixer never says whether the address answers

**Problem.** Settings › Mixer takes an address and gives no sign it reaches a mixer; only the Mixer sheet (from the
player's chips) reads it.

**Proposed change.** A "Check" button, or the mixer's name and model once it answers ("FOH-XR18, XR18").

**Risk.** Sends reads from Settings.

## 10. UX-32 (Low, observed on iPad): yellow and cyan names are faint in System light

**Problem.** In System appearance with the iPad in light mode, ShowKit's name chips draw yellow names (Vox, BV) on
white, hard to read.

**Proposed change.** Use the palette's darker yellow in light mode, as Sunlight does. A ShowKit change (shared with
ShowRecorder), then a version bump here.

**Risk.** Shared code: ShowRecorder's record screen changes too.

## 11. UX-31 (Low, observed on iPad): the iPad uses the iPhone's stacked navigation

**Problem.** On a 13-inch iPad the list is a full-width column and the player replaces it; a sidebar with the Shows and
folders beside the player would fit.

**Proposed change.** NavigationSplitView on iPad (and Mac).

**Risk.** A navigation change across every screen; larger than this pass's smallest-change rule. Not mixer-related.
