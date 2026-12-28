import { type Guide, getItEntry } from "@/lib/guide";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, FORMATS } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/export-stems-from-daw: exporting Stems from a DAW for a virtual soundcheck (planned in
// docs/research/website-more-information.md, item 6).
//
// Rules for this file:
// - The app's side is read from the Swift code (the file and line for each claim are in the PR #238 comments):
//   Packages/SoundcheckKit/Sources/StemFolder/StemFolderScan.swift (the extensions, the folders),
//   ChannelRules.swift (the numbers, stereo pairs, track-number order, duplicates, the limit of 32), ChannelWording.swift
//   (the notes under a moved file), ChannelMapping.swift (the saved file), Playback/AudioFileStemReader.swift and
//   PlaybackSession.swift (converting the rate, padding with silence), App/Player.swift (a Folder of Stems' rates),
//   App/ChannelMappingScreen.swift ("Edit channels", "Don't play", "Reset to automatic"), App/ContentView.swift
//   ("Stems", "Choose folder"). The formats and rates are the main guide's FORMATS. None of it changed after v1.0.1.
// - The DAW steps come only from each maker's current documentation, read on 2026-12-27, including the dialog images
//   (a text search misses them): the REAPER User Guide v7.86 (November 2026), chapter 21, pp. 413-419 (the Consolidate
//   Tracks dialog on p. 414 names its file pattern and its Ignore silence warning); Apple's Logic Pro User Guide for Mac
//   page "Export tracks as audio files" (it lists versions up to 13.0 and does not show which it is showing; it names
//   no file type or bit depth); Avid's Pro Tools Reference Guide 2026.4 (created 4/7/2026), "Bounce Track",
//   printed pp. 1372-1374 (the Track Bounce dialog is on p. 1373). What a page does not say is said so on the page only
//   where it gives the reader something to check, and a line of ours is marked "Our advice": never fill a step in from
//   memory, and never present an inference as the guide's words.
// - We haven't tried these exports with the app: the page says so once and calls nothing tested. It makes no claim
//   about hardware.
// - "Free" is kept out of the words ("open channel"): tests/render.tsx bans it.

const CAMPAIGN = "virtual-soundcheck-export-stems";

export const EXPORT_STEMS_GUIDE: Guide = {
  path: "/virtual-soundcheck/export-stems-from-daw",
  title: "Export Stems from a DAW for a virtual soundcheck",
  description:
    "Export a DAW multitrack as one numbered file per channel for a virtual soundcheck: Reaper, Logic Pro and Pro Tools, and what SoundcheckPlayer reads.",
  lead: "SoundcheckPlayer plays your multitrack back into the Mixer for a virtual soundcheck. It needs your virtual soundcheck files in one shape: one audio file for each channel, in one folder, all starting at the same point. This guide shows how to export that from Reaper, Logic Pro or Pro Tools.",
  intro: [
    "Go straight to [Reaper](#reaper), [Logic Pro](#logic) or [Pro Tools](#protools), or start with [what the folder should look like](#folder).",
    "We haven't tried these exports with SoundcheckPlayer yet. The steps come from each DAW maker's documentation, listed under [Sources](#sources). Try an export of a few tracks well before the day you need it.",
  ],
  before: [
    {
      id: "folder",
      heading: "What the folder should look like",
      paragraphs: ['One folder, with one audio file for each channel, named by its channel number: "01 Kick", "02 Snare", "03 Bass".'],
      bullets: [
        'Names: start each name with a number from 1 to 32, the channel it plays on. "1 Kick", "01 Kick" and "01_Kick" all mean channel 1.',
        "Start: every file should start at the same point, such as the start of the song or the show. SoundcheckPlayer starts every file together. It does not read time stamps or line files up, so a file exported from a later point plays too early. A file that ends sooner is padded with silence.",
        "Format: 24-bit WAV at 44.1, 48, 88.2 or 96 kHz. The app reads [other formats](#formats) too.",
        'Stereo: A stereo file takes two channels, left then right. A stereo "05 Keys" plays on channels 5 and 6, so number the next file 07. Export a mono track as a mono file, and don\'t export a track with more than two channels.',
      ],
    },
    {
      id: "processing",
      heading: "What goes in the files",
      paragraphs: [
        "In a virtual soundcheck the Mixer does the EQ and dynamics, so the files should hold the raw recording, as the main guide says under [what to record](/virtual-soundcheck#tap-point). A file with the DAW's EQ, compression or fader moves in it gets the Mixer's processing on top. Don't normalize the files: it changes each one's level separately.",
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
        text: "Follow the steps for [Reaper](#reaper), [Logic Pro](#logic) or [Pro Tools](#protools). Whichever you use, export every track over the same range, from the very start of the project, as 24-bit WAV: mono for a mono track, stereo for a stereo one.",
      },
      {
        name: "Check the folder.",
        text: "Open it. There should be one file for each track, each name starting with its number. The files can differ in length, but they must all start at the same point. To play from an iPhone or iPad, put the folder where its folder picker can reach it ([choosing a folder](/support#one-file)).",
      },
      CHOOSE_FOLDER_STEP,
      {
        name: "Check the channels.",
        text: 'Pick the folder under Stems. On the player screen, open Channels, then "Edit channels". Each file shows the channel it plays on. Tap a file to put it on other channels, or choose "Don\'t play" to leave it out. "Reset to automatic" starts again. Your choices are saved in a small SoundcheckPlayer.json file in the folder.',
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
        "From the REAPER User Guide, version 7.86 (November 2026), chapter 21. Consolidate/Export Tracks writes one file for each track without track FX, panning or faders, each starting at zero time. Take FX and item settings are included.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick".',
        "Choose File, Consolidate/Export Tracks.",
        'Choose "Entire project", then "All" or "Selected tracks".',
        'Set "Consolidated filename" to "$track". The dialog\'s example, "$tracknumber-$track-consolidated", puts the Reaper track number first, and SoundcheckPlayer would read that as the channel.',
        'Check "Ignore silence shorter than". The guide says its default of 30 seconds suits most cases, and the dialog warns that it can cause multiple files per track. Our advice, not the guide\'s: if a track has a silence longer than that, even before its first sound, enter more seconds than the project lasts.',
        'Leave "Sample rate" and "Channels" on "Auto", choose WAV and a bit depth, and choose an empty output folder.',
        'Turn off "Update project with consolidated files" if you want your project left as it is, then press "Process".',
        "Check that there is exactly one file for each track. If a track gave two, do not use them: the second would play from the start.",
        "Then carry on from step 3 of [the steps](#how).",
        'To keep the project\'s FX, fader and pan in the files instead, choose File, Render, with "Source" set to "Stems (selected tracks)", "Bounds" set to "Custom time range" (enter a start and an end), and "$track" as the "File name". Turn on "Tracks with only mono media to mono files", so mono tracks give mono files, and leave the "Postprocess" options off.',
      ],
    },
    {
      id: "logic",
      heading: "Logic Pro",
      paragraphs: [
        "From the Logic Pro User Guide for Mac, the page Export tracks as audio files. Menu names may differ in your version.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick".',
        "Choose File > Export > All Tracks as Audio Files. It exports all audio, software instrument and Drummer tracks, one file for each track.",
        'Choose a "File Type" and a "Bit Depth". The page does not list the choices. Our advice: WAV and 24-bit, if they are offered.',
        'Select "Bypass Effect Plug-ins", so the files are exported without the tracks\' effect plug-ins, and leave "Include Volume/Pan Automation" off. Apple says that for use in another app, exporting with no volume and pan automation is generally desirable. It does not say whether a track\'s fader level is applied.',
        'Set "Normalize" to "Off".',
        '"Include Audio Tail" can be on or off: files of different lengths are fine.',
        'In the "Pattern" field, drag "Track Name" alone, and check the example file name under it.',
        'Browse to an empty folder and click "Save".',
        "Apple's page does not say whether a mono track gives a mono file. Once the folder is loaded, check in \"Edit channels\" that each mono track takes one channel.",
        "Check that the files line up. Apple's page does not say where these files start, so make sure a known point, such as the first downbeat, falls at the same time in two files from different tracks.",
        "Then carry on from step 3 of [the steps](#how).",
      ],
    },
    {
      id: "protools",
      heading: "Pro Tools",
      paragraphs: [
        "From the Pro Tools Reference Guide, version 2026.4 (created 4/7/2026), Bounce Track. The guide says you can select the tracks you want and bounce them to disk.",
      ],
      bullets: [
        'Name each track with its number first, like "01 Kick".',
        "Clear any timeline selection. The guide says a bounce then starts at the beginning of the session and ends with the last audio on the track. With a selection, it includes only the selection.",
        "Our advice: to keep the DAW's processing out of the files, make the inserts on audio tracks inactive first. Leave an Instrument track's instrument active. The guide says Bounce Mix applies active inserts and that the Track Bounce dialog has the same options, but it does not say outright whether Track Bounce includes a track's inserts.",
        "Select the tracks, then choose Track > Bounce.",
        'In the Track Bounce dialog, choose "WAV (BWF)", "Interleaved", a "Bit Depth" and a "Sample Rate". Leave "Render Volume Automation", "Render Pan Automation" and "Pad To Frame Boundary" off. The guide says that without pan automation, each bounce gives one file with the same channel width as its track, so a mono track gives a mono file.',
        'Leave "Name Prefix" empty if Pro Tools lets you, then check that each file name starts with its number. A prefix in front would hide the channel number, and the guide does not say how it is joined to the track name.',
        'Choose an empty folder as the "File Destination", then click "Bounce".',
        "Then carry on from step 3 of [the steps](#how).",
      ],
    },
  ],
  faq: [
    {
      id: "formats",
      question: "Which formats and sample rates can I export?",
      answer: `${FORMATS}. The file names can end in .wav, .wave, .bwf, .aif, .aiff, .aifc, .caf, .m4a, .flac, .mp3 or .aac, and other files in the folder are ignored. The app's own tests cover 24-bit WAV and AIFF and 32-bit float WAV and CAF, not 16-bit files or other sample rates. Files may differ in rate: each is converted to the audio interface's rate as it plays, and the app never changes the Mixer's rate.`,
    },
    {
      id: "same-number",
      question: "What happens to a file with no number, or two files with the same number?",
      answer:
        'A file with no number, or a number above 32, goes to the lowest open channel, in name order. A stereo file goes to the lowest open pair, such as 3 and 4. When two files have the same number, the first in name order keeps it and the other moves to the lowest open channel. "Edit channels" shows where each file plays, and you can change any of them. There are 32 channels, and a file with no open channel left does not play.',
    },
    {
      id: "stereo-numbers",
      question: "What if the number after a stereo file is also used?",
      answer:
        'With a stereo "05 Keys" and a "06 Bass", the app treats the numbers as track numbers, not channels. It lays the files out in number order from channel 1, two channels for each stereo file. To keep the numbers as channels, skip the number after a stereo file.',
    },
    {
      id: "folders",
      question: "Can I keep several songs in one folder?",
      answer:
        "Yes. Put each song in its own folder and choose the folder that holds them. The folder you pick, and each folder directly inside it that holds audio files, are listed under Stems, one entry each. Folders further down are not read. A folder named Shows, or one that holds a Take.json file, is ShowRecorder's and is left out.",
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
      covers: "chapter 21: Consolidate/Export Tracks and Render to File.",
    },
    {
      text: "Logic Pro User Guide for Mac: Export tracks as audio files",
      href: "https://support.apple.com/guide/logicpro/export-tracks-as-audio-files-lgcpb27f70f9/mac",
      covers: "File > Export > All Tracks as Audio Files and its options. The page lists versions up to Logic Pro for Mac 13.0 and does not show which one it is showing.",
    },
    {
      text: "Pro Tools Reference Guide, version 2026.4",
      href: "https://resources.avid.com/SupportFiles/PT/Pro_Tools_Reference_Guide_2026.4.pdf",
      covers: "Bounce Track and Bounce Options.",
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
