import { type QuestionEntry, type Step, plain } from "@/lib/guide";
import { GUIDE_SHOTS } from "@/lib/screenshots";
import { AUDIO_FORMATS, TESTFLIGHT_URL, betaCta } from "@/lib/site";

// The words of /virtual-soundcheck, the guide for any Mixer, for a live-sound engineer. The steps for one Mixer family
// are on their own pages (lib/guides/*.ts), listed under GUIDES_BY_MIXER. The page renders from this file, and its
// structured data (HowTo and FAQPage) is built from the same strings, so the two never say different things.
//
// Rules for this file:
// - "virtual soundcheck" is lowercase and only describes what the app does. VIRTUAL SOUNDCHECK is Yamaha's US
//   trademark (reg. 3535630; see the repo's CLAUDE.md), so it is never the app's name and never implies a Yamaha link.
// - Every fact has a source in the app's code or docs, noted next to it. Say nothing that is not built today.
// - Real-hardware testing so far (Eric, 2026-12-03): the XR18 only, from an iPhone and from a Mac. The MR18 is
//   supported (the same X Air driver) but has not been run, and neither has an iPad, so nothing says either was tested.
// - Switching exists for the X Air Mixers (and, in the iPhone and iPad beta only, the X32 and M32). Name another Mixer only to link its
//   guide, and promise nothing.
// - No price, no App Store link, no ratings or quotes, no em dashes, no exclamation points.
// - Capitalize the glossary words (GLOSSARY.md): Stem, Take, Show, Marker, Mixer, Folder of Stems.

export const PAGE_PATH = "/virtual-soundcheck";
export const PAGE_TITLE = "How to do a virtual soundcheck";
export const HOWTO_TITLE = "How to do one with any Mixer";

export type { QuestionEntry, Step };

// The steps every guide shares: the multitrack, the folder and the Take. The guides by Mixer (lib/guides/*.ts) use
// them too. Sources:
// Choose the folder: App/ContentView.swift, the empty library screen and `showRecorderHint` (lines 60-113).
//    The picker chooses a folder (`.fileImporter(allowedContentTypes: [.folder])`). That files look grayed out and
//    that "Open" is at the top come from a tester's report on an iPhone (2026-12-03), not from a device check, so
//    those words are about the iPhone and iPad only and say nothing of the Mac's panel.
//    Which folders open (read in the code, #143, #149, #150): ShowRecorder's folder, its "Shows" folder, or a Drive
//    folder that holds Show folders lists the Shows; one Show's folder lists its Takes; one Take's folder lists that
//    Take (ShowTakes/ShowRecorderFolder.swift). A folder of audio files, or a folder of such folders, loads as Folders
//    of Stems (StemFolder/StemFolderScan.swift).
// Pick: Packages/SoundcheckKit/Sources/StemFolder/ChannelRules.swift (numbered files, then the lowest open channels,
//    stereo takes two), App/ChannelMappingScreen.swift ("Edit channels", "Don't play", nothing plugged in),
//    docs/adr/0001-soundcheckplayer-json.md.
// Mix: docs/app-store/listing.md, claims table (#75, #68): Marker jumps, drag, 10-second skips with no Markers.
export const CHOOSE_FOLDER_STEP: Step = {
  name: "Choose the folder.",
  text: 'Open SoundcheckPlayer. The first screen asks "Where are your Stems?" Tap "Choose folder". For ShowRecorder on an iPhone, choose On My iPhone › ShowRecorder, its Drive folder, one Show or one Take. For a DAW export, choose the folder it exported to, or a folder of such folders. On an iPhone or iPad, go to the folder in the picker, then tap "Open". The files look gray; you don\'t pick them. [Which folders open](/support#one-file) is on the support page.',
  shot: GUIDE_SHOTS.folderPicker,
};

export const PICK_STEP: Step = {
  name: "Pick a Take or a Folder of Stems.",
  text: 'In a folder, a file whose name starts with a number, like "01 Kick", plays on that channel, and the other files fill the lowest open channels. A stereo file takes two channels. "Edit channels" lets you move a file or leave it out, with nothing plugged in. Your choice is saved in a small SoundcheckPlayer.json file in that folder.',
};

export const MIX_STEP: Step = {
  name: "Mix.",
  text: "Work on EQ, dynamics, effects and monitor mixes while the show plays. Jump from Marker to Marker in a ShowRecorder Take, drag the playhead, or skip 10 seconds back and forward when there are no Markers.",
};

// The HowTo for any Mixer. Sources, beyond the shared steps:
// Put the channels on USB: App/ContentView.swift `MixerAddressSections` (the address), App/MixerRouting.swift (X Air
//    switching), App/PlayerScreen.swift ("Set these to USB on the mixer", "No mixer is set up, so nothing was
//    switched."), Packages/SoundcheckKit/Sources/PlayerLayout/MixerSheet.swift (the hand-set list).
// Press Play: Packages/SoundcheckKit/Sources/PlayerLayout/PlayerChips.swift ("won't play", past the outputs).
// Put the inputs back: App/ContentView.swift `RestoreBanner`, App/MixerInputsSections.swift ("AD gain is shown only,
//    never changed"). With no Mixer set up the app sends nothing, so it has nothing to put back.
export const STEPS: Step[] = [
  {
    name: "Get your multitrack.",
    text: "Record the show with ShowRecorder, or export one Stem per channel from your DAW. Both are covered below, under Where the multitrack comes from.",
  },
  CHOOSE_FOLDER_STEP,
  PICK_STEP,
  {
    name: "Connect to the Mixer's USB port.",
    text: "Plug the iPhone or Mac into the Mixer's USB port, or the USB port of its audio card. Each Stem goes out on its own USB channel.",
  },
  {
    name: "Put the channels on USB.",
    text: 'On an XR18 or MR18, set the Mixer\'s address in Settings, and the app switches the channels for you when you press Play, after it asks: see the [XR18 and MR18 guide](/virtual-soundcheck/xr18). On another Mixer, leave the address empty. The app then switches nothing and shows the hand-set list, the channels under "Set these to USB on the mixer". Set those channels to their USB returns on the Mixer yourself.',
  },
  {
    name: "Press Play.",
    text: "The Stems play, each on its own channel. If the interface has fewer outputs than the Stems need, the app says which channels won't play.",
  },
  MIX_STEP,
  {
    name: "Put the inputs back.",
    text: "On an XR18 or MR18, [Restore](/support#restore) puts the channels back the way they were. SoundcheckPlayer never changes preamp gain. On another Mixer, set the channels back to their inputs yourself.",
  },
];

// The guides for one Mixer family, listed on this page under "Guides by Mixer". Each is its own page under
// /virtual-soundcheck, with its data in lib/guides/*.ts. `menu` is the line under its name in the header's Guides panel:
// no more than its guide says.
export type GuideLink = { href: string; text: string; note: string; menu: string };

export const GUIDES_BY_MIXER: GuideLink[] = [
  {
    href: "/virtual-soundcheck/xr18",
    text: "XR18 and MR18",
    note: "the app switches the channels to USB and back. Tested on a real XR18.",
    menu: "Switched to USB for you",
  },
  {
    href: "/virtual-soundcheck/x32",
    text: "X32 and M32",
    note: "the hand-set list of channels to put on the card, and switching in the iPhone and iPad beta, not yet run on a real desk.",
    menu: "A hand-set list; switching in the iPhone and iPad beta",
  },
  {
    href: "/virtual-soundcheck/wing",
    text: "WING",
    note: "the hand-set list of channels to patch to USB Audio on the WING.",
    menu: "A hand-set list for its ALT inputs",
  },
];


// The formats. Sources: Packages/SoundcheckKit/Sources/StemFolder/StemFolderScan.swift (`audioExtensions`),
// Packages/SoundcheckKit/Tests/PlaybackTests/StemFormatTests.swift and AudioFileStemReaderTests.swift (`commonRates`;
// MP3 stops at 48 kHz), Packages/SoundcheckKit/Sources/Playback/AudioFileStemReader.swift (converted as it plays).
export const FORMATS = `${AUDIO_FORMATS}, mono or stereo, at 44.1, 48, 88.2 or 96 kHz (MP3 at 44.1 or 48 kHz)`;

export type ComparisonRow = { topic: string; laptop: string; phone: string };

// A laptop with a DAW and a phone with SoundcheckPlayer. The laptop side is what any DAW does, with no product named
// and no numbers. The phone side is the app's real limits: it only plays (CLAUDE.md, issue #1), the switching and
// hand-set list (sources above), and it is in testing (lib/site.ts, TESTFLIGHT_URL).
export const COMPARISON: ComparisonRow[] = [
  {
    topic: "Setting up",
    laptop: "Build a session and route each track to its USB output.",
    phone: "Choose a folder. Numbered files go to their channels, and Edit channels moves any of them.",
  },
  {
    topic: "What it does",
    laptop: "Playback, with full editing, plugins and recording.",
    phone: "Playback only: no recording, editing, plugins, looping or mixing in the app.",
  },
  {
    topic: "Finding a song",
    laptop: "The DAW's timeline and its own ways to jump and loop.",
    phone: "Markers in a ShowRecorder Take, the playhead, and 10-second skips.",
  },
  {
    topic: "The Mixer's inputs",
    laptop: "You switch them to USB yourself, and back afterward.",
    phone: "On an XR18 or MR18 it asks, switches the channels it plays on, and Restore puts them back. Other Mixers are switched by hand from a list it shows.",
  },
  {
    topic: "More Stems than outputs",
    laptop: "You decide what to route in the session.",
    phone: "Channels past the interface's outputs won't play, and the app says which.",
  },
  {
    topic: "Where to get it",
    laptop: "The DAW you already use.",
    phone: "In testing, not on the App Store.",
  },
];

// The FAQ. Sources: as for the steps above; the requirements are project.yml's deployment targets; "does not record"
// is CLAUDE.md and the spec (issue #1); "Get the beta" follows betaCta() in lib/site.ts.
export function virtualSoundcheckFaq(testflightUrl: string | null = TESTFLIGHT_URL): QuestionEntry[] {
  const cta = betaCta(testflightUrl);
  const get = cta.testflight
    ? { text: "Join the public beta on TestFlight", href: cta.href }
    : { text: "Leave your email on the home page", href: `/${cta.href}` };
  return [
    {
      id: "what",
      question: "What is a virtual soundcheck?",
      answer:
        "Playing a multitrack recording of a show back into the same Mixer, each track on the channel it came from, in place of the live inputs, so you can work on the mix without the band.",
    },
    {
      id: "xr18",
      question: "How do I do a virtual soundcheck on an XR18?",
      answer:
        "Record every channel, or export Stems from a DAW. In SoundcheckPlayer, choose the folder and a Take, set the XR18's address in Settings, connect to its USB port and press Play. The app asks, then switches those channels to USB, and Restore puts them back when you are done. The XR18 and MR18 guide has every step.",
      link: { text: "The XR18 and MR18 guide", href: "/virtual-soundcheck/xr18" },
    },
    {
      id: "laptop",
      question: "Can I do a virtual soundcheck without a laptop?",
      answer: "Yes. With SoundcheckPlayer, an iPhone with iOS 26 plays the Stems into the Mixer over USB.",
    },
    {
      id: "mr18",
      question: "Does it work with an MR18?",
      answer: "SoundcheckPlayer is built to switch an MR18 to USB and back the same way as an XR18. The MR18 has not been tested on real hardware yet; the XR18 has.",
    },
    {
      id: "formats",
      question: "Which file formats can I use?",
      answer: `${FORMATS}. Files at another sample rate are converted as they play.`,
    },
    {
      id: "record",
      question: "Does SoundcheckPlayer record?",
      answer: "No. It only plays. ShowRecorder, a separate app from the same maker, records.",
    },
    {
      id: "settings",
      question: "Will it change my Mixer's settings?",
      answer:
        "Only the channels it plays on, and only after it asks. Restore puts them back the way they were. It never changes preamp gain.",
    },
    {
      id: "get",
      question: "How do I get SoundcheckPlayer?",
      answer: `It is in testing. ${get.text}${cta.testflight ? "." : " to get the TestFlight invite."}`,
      link: get,
    },
  ];
}

// schema.org data for the steps and the FAQ, built from the strings the page shows.
export function howToJsonLd() {
  return {
    "@context": "https://schema.org",
    "@type": "HowTo",
    name: HOWTO_TITLE,
    step: STEPS.map((step, i) => ({ "@type": "HowToStep", position: i + 1, name: step.name, text: plain(step.text) })),
  };
}

export function faqJsonLd(testflightUrl: string | null = TESTFLIGHT_URL) {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: virtualSoundcheckFaq(testflightUrl).map((entry) => ({
      "@type": "Question",
      name: entry.question,
      acceptedAnswer: { "@type": "Answer", text: entry.answer },
    })),
  };
}
