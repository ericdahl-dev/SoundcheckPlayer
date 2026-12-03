# 0001: The operator's channels are saved in `SoundcheckPlayer.json`

Status: accepted, 2026-12-02 (#33, #23)

## Context

The operator can change the channel of any file in a Folder of Stems, or of any Stem in a Take (#23, rule 5), and
often does it at home the night before. The mapping has to survive restarts and follow the folder to another iPhone,
an iPad or the Mac. SoundcheckPlayer must never change the DAW's files or ShowRecorder's `Take.json`.

## Decision

The channels are saved twice: in the app, and as `SoundcheckPlayer.json` in the folder itself. When both exist, the
folder's file wins, since it may come from another device. If the folder can't be written, the app's copy is still
kept.

The file holds only what the operator changed, by file name. The automatic rules fill in everything else when the
folder is opened.

```json
{
  "version": 1,
  "channels": {
    "07 Keys.wav": [9, 10],
    "Click.wav": []
  }
}
```

- `version`: 1. A reader ignores a file with a version it doesn't know, and uses the automatic rules.
- `channels`: each changed file's channels from 1, two for a stereo file (left, then right). An empty list means the
  file doesn't play.
- "Reset to automatic" writes an empty `channels`.

## Consequences

- A renamed file loses its saved channel and goes back to the automatic rules.
- SoundcheckPlayer writes one file into folders it plays; nothing else in them is changed.
