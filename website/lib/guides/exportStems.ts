import { type Guide, getItEntry } from "@/lib/guide";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, FORMATS } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/export-stems-from-daw: exporting Stems from a DAW for a virtual soundcheck (planned in
// docs/research/website-more-information.md, item 6).
//
// Rules for this file:
// - The app's side is read from the Swift code, with the file and line in the PR that added this page:
//   Packages/SoundcheckKit/Sources/StemFolder/StemFolderScan.swift (the extensions, the folders),
//   ChannelRules.swift (the numbers, stereo, track-number order, duplicates, the limit of 32), ChannelWording.swift
//   (the notes under a moved file), ChannelMapping.swift (the saved file), Playback/AudioFileStemReader.swift and
//   PlaybackSession.swift (converting the rate, padding with silence), App/Player.swift (a Folder of Stems' rates),
//   App/ChannelMappingScreen.swift ("Edit channels", "Don't play", "Reset to automatic"), App/ContentView.swift
//   ("Stems", "Choose folder"). The formats and rates are the main guide's FORMATS. None of it changed after v1.0.1.
// - The DAW steps come only from each maker's current documentation, read on 2026-12-27: the REAPER User Guide
//   v7.86 (November 2026), chapter 21; Apple's Logic Pro User Guide for Mac page "Export tracks as audio files"
//   (the page lists versions up to 13.0 and does not show which it is showing); Avid's Pro Tools Reference Guide
//   2026.4 (created 4/7/2026). What a page does not say is said so on the page: never fill a step in from memory.
// - Nobody has recorded running these exports through the app: the page says so and calls nothing tested. It makes
//   no claim about hardware.
// - "Free" is kept out of the words ("open channel"): tests/render.tsx bans it.

const CAMPAIGN = "virtual-soundcheck-export-stems";

export const EXPORT_STEMS_GUIDE: Guide = {
  path: "/virtual-soundcheck/export-stems-from-daw",
  title: "Export Stems from a DAW for a virtual soundcheck",
  description:
    "Export a DAW multitrack as one numbered file per channel for a virtual soundcheck: Reaper, Logic Pro and Pro Tools, and what SoundcheckPlayer reads.",
  lead: "A virtual soundcheck plays your multitrack back into the Mixer, so SoundcheckPlayer needs your virtual soundcheck files in one shape: one audio file for each channel, in one folder, all starting at the same point. This guide shows how to export that from Reaper, Logic Pro or Pro Tools, and what the app expects.",
  intro: [
    "Nobody has recorded running these exports through SoundcheckPlayer. What the app reads comes from its code, and each DAW's steps come from its maker's documentation, listed under Sources. Where a maker's page leaves something open, this page says so. Try an export of a few tracks well before the day you need it.",
  ],
  before: [
    {
      id: "folder",
      heading: "What the folder should look like",
      paragraphs: [
        'One audio file for each channel, in one folder, with the channel number at the start of each name: "01 Kick", "02 Snare", "03 Bass". A name that starts with a number from 1 to 32 plays on that channel. "1 Kick", "01 Kick" and "01_Kick" all mean channel 1.',
        "Every file should start at the same point, such as the start of the song or the show. SoundcheckPlayer starts every file together, at its first sample. It does not read a file's time stamp or line files up, so a file that starts late plays late. A file that ends sooner is padded with silence.",
      ],
      bullets: [
        "Formats: .wav, .wave, .bwf, .aif, .aiff, .aifc, .caf, .m4a, .flac, .mp3 and .aac, in upper or lower case. Other files in the folder, and files whose names start with a dot, are ignored.",
        "Bit depth: the app's own tests cover 24-bit WAV and AIFF and 32-bit float WAV and CAF. 16-bit files are not in its tests.",
        "Sample rate: 44.1, 48, 88.2 or 96 kHz (MP3 at 44.1 or 48 kHz). Other rates are not in its tests. Files may differ: each is converted to the audio interface's rate as it plays, and the app never changes the Mixer's rate.",
        "Mono or stereo: a mono file plays on one channel. A stereo file takes two channels, side by side, left then right. Export a mono track as a mono file and a stereo track as one stereo file. The app is built for mono and stereo files, so don't export a track with more channels.",
        'Numbers and stereo: a stereo file numbered 5 plays on channels 5 and 6. If the number after a stereo file is also used (a stereo "05 Keys" and a "06 Bass"), the app treats the numbers as track numbers, not channels, and lays the files out in number order from channel 1, two channels for each stereo file. To keep the numbers as channels, skip the number after a stereo file.',
        'No number, or the same number: a file with no number, or a number above 32, goes to the lowest open channel, in name order. When two files have the same number, the first in name order keeps it and the other moves to the lowest open channel. "Edit channels" shows each move, and you can change any of them. There are 32 channels, and a file with no open channel left does not play.',
        "Folders: choose the folder that holds the files, or a folder of such folders. The folder you pick, and each folder directly inside it that holds audio files, are listed under Stems, one entry each, so each song can have its own folder. Folders further down are not read. A folder named Shows, or one that holds a Take.json file, is ShowRecorder's and is left out.",
      ],
    },
    {
      id: "processing",
      heading: "What goes in the files",
      paragraphs: [
        "In a virtual soundcheck the Mixer does the EQ and dynamics, so the files should hold the raw recording, as the main guide says under [what to record](/virtual-soundcheck#tap-point). A file with the DAW's EQ, compression or fader moves in it gets the Mixer's processing on top. Don't normalize either: it changes each file's level on its own.",
        `Recorded with [ShowRecorder](${showRecorderLink("/", CAMPAIGN)}) instead? Its Takes need no export.`,
      ],
    },
  ],
  howTo: {
    id: "how",
    title: "How to export Stems from a DAW",
    intro: [],
    steps: [
      {
        name: "Name the tracks.",
        text: 'In the DAW, give each track its channel number first, like "01 Kick", so the file names come out right. Use the numbers the channels have on the Mixer.',
      },
      {
        name: "Export one file for each track.",
        text: "Export every track as its own file over the same range, from the very start of the project, as 24-bit WAV: mono for a mono track, stereo for a stereo one. The steps for [Reaper](#reaper), [Logic Pro](#logic) and [Pro Tools](#protools) are below.",
      },
      {
        name: "Check the folder.",
        text: "Open it. There should be one file for each track, each name starting with its number, and the files should be about the same length.",
      },
      CHOOSE_FOLDER_STEP,
      {
        name: "Check the channels.",
        text: 'On the player screen, open Channels, then "Edit channels". Each file shows the channel it plays on, with a note when it moved. Tap a file to put it on other channels, or choose "Don\'t play" to leave it out. "Reset to automatic" starts again. Your choices are saved in a small SoundcheckPlayer.json file in the folder.',
      },
      {
        name: "Put the channels on USB and play.",
        text: "Plug in the Mixer and set its channels to USB. The [XR18 and MR18 guide](/virtual-soundcheck/xr18), the [X32 and M32 guide](/virtual-soundcheck/x32), the [WING guide](/virtual-soundcheck/wing) and the [main guide](/virtual-soundcheck#guides) have the steps for each Mixer.",
      },
    ],
  },
  after: [
    {
      id: "reaper",
      heading: "Reaper",
      paragraphs: [
        "These steps follow the REAPER User Guide, version 7.86 (November 2026), chapter 21. The option names are the guide's.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick", and select the tracks to export.',
        "Choose File, Render. For Source, choose Stems (selected tracks). The guide says this writes a separate file for each selected track.",
        "For Bounds, choose Custom time range and enter a start and an end, so every file starts where you say. The guide says Entire project uses the markers named =START and =END if the project has them, and does not say where it starts without them.",
        "For File name, use the $track wildcard, so each file is named after its track. The Wildcards button lists the others.",
        "Set the Sample Rate and the Channels (the guide lists mono, stereo or a number). Turn on the option for tracks with only mono media items, so mono tracks render as mono files.",
        "Choose WAV as the output format and set its bit depth.",
        "Under Postprocess, leave normalizing, trimming silence and fades off. The guide lists them as options, and each changes a file on its own.",
        "Render the files. The guide says Stems (selected tracks) renders each track after its FX, fader and pan, so the files carry the project's processing.",
        "For files without track FX and panning, the guide points to File, Consolidate/Export Tracks. Choose Entire project, Time selection or Custom selection, then All or Selected tracks, set the format and bit depth, and press Process. The guide says each file starts at zero time, and to leave Ignore silence at its default of 30 seconds, a setting meant to stop one track becoming several files. It does not say how these files are named, so check them.",
      ],
    },
    {
      id: "logic",
      heading: "Logic Pro",
      paragraphs: [
        "These steps follow the Logic Pro User Guide for Mac, the page Export tracks as audio files. The page lists versions up to Logic Pro for Mac 13.0 and does not show which one it is showing, so check the menu names in your version.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick".',
        "Choose File > Export > All Tracks as Audio Files. The page says it exports all audio, software instrument and Drummer tracks, one file per track.",
        "Choose a File Type and a Bit Depth.",
        "Select Bypass Effect Plug-ins, so the files carry none of the project's plug-ins, and leave Include Volume/Pan Automation off. The page says that for use in another app, exporting with no volume and pan automation is generally desirable. It does not say whether a track's fader level is applied.",
        "Set Normalize to Off. The page's other choices are Overload Protection Only and On.",
        "Include Audio Tail makes a file longer to hold the instrument release and any reverb or delay tail. That is fine here: a shorter file is padded with silence.",
        "Build the file name in the Pattern field by dragging elements. With the number in the track name, drag Track Name alone, and check the example file name under the elements.",
        "Browse to an empty folder and click Save.",
        "Apple's page does not say where these files start, only that there is one file for each track. Its Range choice is described for exporting one track, not all tracks. Before you rely on the files, check that a known point, such as the first downbeat, falls at the same time in two files from different tracks.",
      ],
    },
    {
      id: "protools",
      heading: "Pro Tools",
      paragraphs: [
        "These steps follow the Pro Tools Reference Guide, version 2026.4 (created 4/7/2026). The pages checked describe no single command that writes one file for each track, so these steps use Consolidate and Export Clips as Files, which the guide does describe.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick".',
        "With the Selector tool, select all the tracks over the same range, from the very start of the session to past the last clip. The guide says consolidating writes a new audio file of the entire selection, including any blank space, so each file should start where the selection starts.",
        "Choose Edit > Consolidate (Option+Shift+3 on a Mac, Alt+Shift+3 on Windows). The guide describes this for the clips of one track and does not say what a selection across several tracks gives. If you do not get one file for each track, repeat it for each track.",
        "The guide says consolidating does not include a track's automation. For a file with automation applied it points to Bounce Mix. Bounce Mix writes a Mix Source, such as a bus or an output path, so it gives one file for each track only if each track has its own path.",
        "In the Clip List, select the new clips, then choose Export Clips as Files from the Clip List menu.",
        "In the Export Selected dialog, set the File Type, Format, Bit Depth and Sample Rate, and choose the Destination Directory. Choose how to handle duplicate file names, then click Export. For a stereo track, the guide's Stereo Interleaved format joins the .L and .R clips into one stereo file.",
        "The guide does not say how an exported file is named from its clip. Check the names, and rename a file that does not start with its number.",
      ],
    },
  ],
  faq: [
    {
      id: "names",
      question: "How should I name the files for SoundcheckPlayer?",
      answer: 'Start each name with the channel number, like "01 Kick". A name that starts with a number from 1 to 32 plays on that channel.',
    },
    {
      id: "start",
      question: "Do all the files have to start at the same point?",
      answer:
        "Yes. SoundcheckPlayer starts every file together and does not line them up. A file that ends sooner is padded with silence, so the lengths can differ.",
    },
    {
      id: "formats",
      question: "Which formats and sample rates can I export?",
      answer: `${FORMATS}. Files at another sample rate are converted as they play.`,
    },
    {
      id: "same-number",
      question: "What happens to a file with no number, or two files with the same number?",
      answer:
        'A file with no number goes to the lowest open channel. When two files have the same number, the first in name order keeps it and the other moves to the lowest open channel. "Edit channels" shows each move, and you can change any of them.',
    },
    {
      id: "stereo",
      question: "Do I export a stereo track as one file?",
      answer:
        "Yes. A stereo file takes two channels, side by side. Export each stereo track as one stereo file and each mono track as a mono file.",
    },
    {
      id: "processing",
      question: "Should the files have the DAW's EQ and compression in them?",
      answer:
        "No, if you can avoid it. The Mixer does the EQ and dynamics in a virtual soundcheck, so the files should hold the raw recording. A file with the DAW's processing in it gets the Mixer's processing on top.",
    },
    {
      id: "folders",
      question: "Can I keep several songs in one export?",
      answer:
        "Put each song in its own folder and choose the folder that holds them. The folder you pick, and each folder directly inside it that holds audio files, are listed under Stems, one entry each.",
    },
    getItEntry(),
  ],
  sources: [
    {
      text: "SoundcheckPlayer's source code",
      href: "https://github.com/ericdahl-dev/SoundcheckPlayer",
      covers: "the file types, the channel numbers, stereo files, folders and sample rates.",
    },
    {
      text: "REAPER User Guide, version 7.86 (November 2026)",
      href: "https://www.reaper.fm/userguide/ReaperUserGuide786c.pdf",
      covers: "chapter 21: Render to File, its Source options, and Consolidate/Export Tracks.",
    },
    {
      text: "Logic Pro User Guide for Mac: Export tracks as audio files",
      href: "https://support.apple.com/guide/logicpro/export-tracks-as-audio-files-lgcpb27f70f9/mac",
      covers: "File > Export > All Tracks as Audio Files and its options.",
    },
    {
      text: "Pro Tools Reference Guide, version 2026.4",
      href: "https://resources.avid.com/SupportFiles/PT/Pro_Tools_Reference_Guide_2026.4.pdf",
      covers: "Consolidating Clips, Exporting a Clip as a New Audio File, and Bounce Mix.",
    },
    {
      text: "ShowRecorder",
      href: showRecorderLink("/", CAMPAIGN),
      covers: "recording every channel to its own file, with no export.",
    },
  ],
  smallPrint: [
    '"virtual soundcheck" is used here only to describe playing a recording back through a Mixer. SoundcheckPlayer is not affiliated with Yamaha.',
    "SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas, Music Tribe, Cockos, Apple or Avid. XR18, MR18, X32, M32, WING, REAPER, Logic Pro and Pro Tools are trademarks of their owners and are named only to describe compatibility and how to export.",
  ],
};
