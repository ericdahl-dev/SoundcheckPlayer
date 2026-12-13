import { type Guide, getItEntry } from "@/lib/guide";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, MIX_STEP, PICK_STEP } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/wing: a virtual soundcheck on a Behringer WING (Eric, 2026-12-05: publish now, with the
// hand-set list only).
//
// Rules for this file:
// - SoundcheckPlayer doesn't switch a WING (issue #174 is open). Say so plainly, and promise nothing: no "soon", no
//   beta, no issue number.
// - Nothing has been run on a WING, from any device. Say what Behringer and users report about a Mac, an iPad and an
//   iPhone, and no more.
// - App words are quoted from the app: App/PlayerScreen.swift ("Set these to USB on the mixer"), and with no address
//   set the app sends nothing (App/MixerRouting.swift).
// - WING facts come from Behringer's documents (sources below) and one forum thread, as read for ShowRecorder's WING
//   recording guide (ShowRecorder website/app/guides/record/wing/content.mdx).

const CAMPAIGN = "virtual-soundcheck-wing";

export const WING_GUIDE: Guide = {
  path: "/virtual-soundcheck/wing",
  title: "WING virtual soundcheck from an iPhone or Mac",
  // "Behringer" is how people search for it; under 60 characters, so no site name after it.
  searchTitle: "Behringer WING virtual soundcheck from iPhone or Mac",
  description:
    "Play a show's Stems into a Behringer WING over USB, each on its own channel's ALT input. SoundcheckPlayer lists the channels to patch. Step by step.",
  lead: "SoundcheckPlayer plays a multitrack into a WING over USB, each Stem on its own channel. It shows a hand-set list of the channels to play on, and you patch them on the WING.",
  intro: [
    "SoundcheckPlayer doesn't switch a WING's inputs: you set them on the WING, and the app sends nothing to it. SoundcheckPlayer has not been run on a WING. It has been tested on a real XR18, from an iPhone and from a Mac.",
    "For any other Mixer, see [How to do a virtual soundcheck](/virtual-soundcheck).",
  ],
  before: [
    {
      id: "need",
      heading: "What you need",
      paragraphs: [],
      bullets: [
        "A Behringer WING, WING COMPACT or WING RACK. Its rear USB port carries up to 48 channels each way.",
        "An iPhone with iOS 26 or a Mac with macOS 26, with SoundcheckPlayer.",
        "A cable from the iPhone or Mac to the WING's rear USB port, which is type B.",
        "A multitrack: a ShowRecorder Take, or a Folder of Stems exported from a DAW.",
      ],
    },
    {
      id: "devices",
      heading: "A Mac, an iPad or an iPhone on a WING",
      paragraphs: [
        "Behringer names neither the iPhone nor the iPad for the WING's USB audio, and doesn't say it works with no driver. One forum user reports that a Mac sees it with no driver. The reports from iPad users differ: one says it works, another found that it didn't on three iPads. There is no report for an iPhone. Try yours before a show.",
      ],
    },
    {
      id: "main-alt",
      heading: "MAIN and ALT inputs",
      paragraphs: [
        "Each WING channel has a MAIN and an ALT input. Patch the live source to MAIN and the playback to ALT, and the channel plays one or the other. SETUP > AUDIO > INPUT SELECT switches all 40 channels and 8 aux between MAIN and ALT at once.",
      ],
    },
  ],
  // Sources, step by step: as in lib/virtualSoundcheck.ts for the shared steps, and
  // USB AUDIO and the clock: WING manual and Remote Protocols (2 x 2 up to 48 x 48; 48 kHz is the clock Behringer's
  //    spec tables list, and 44.1 kHz over USB is not confirmed). The app converts files to the interface's rate
  //    (Packages/SoundcheckKit/Sources/Playback/AudioFileStemReader.swift).
  // Disk mode: WING Quick Start Guide (WING OS and WING DATA turn the port into a USB disk; the manual has the screen show OS or DATA).
  // ALT: WING manual (ROUTING > CHANNELS, MAIN and ALT; INPUT SELECT).
  howTo: {
    id: "how",
    title: "How to do a virtual soundcheck on a WING",
    intro: [],
    steps: [
      {
        name: "Get your multitrack.",
        text: `Record the show with ShowRecorder ([how to record a WING](${showRecorderLink("/guides/record/wing", CAMPAIGN)})), or export one Stem per channel from your DAW ([where the multitrack comes from](/virtual-soundcheck#source)).`,
      },
      CHOOSE_FOLDER_STEP,
      PICK_STEP,
      {
        name: "Set the WING's USB audio.",
        text: "On the WING, set SETUP > AUDIO > USB AUDIO to cover every Stem, such as 48 x 48, and the clock at SETUP > AUDIO > AUDIO CLOCK to 48 kHz. SoundcheckPlayer converts files at another rate as they play.",
      },
      {
        name: "Connect to the WING's USB port.",
        text: "Plug the iPhone or Mac into the WING's rear USB port. If the WING's screen shows OS or DATA, the port is in disk mode, a USB disk: eject it to get USB audio back.",
      },
      {
        name: "See which channels to patch.",
        text: 'Leave the Mixer\'s address empty in Settings. SoundcheckPlayer then sends nothing to the WING and shows the hand-set list: the channels to play on, under "Set these to USB on the mixer".',
      },
      {
        name: "Patch those channels' ALT inputs.",
        text: "On ROUTING > CHANNELS, set the ALT input of each listed channel to the USB Audio input of the same number, then switch those channels to ALT.",
      },
      {
        name: "Press Play.",
        text: "The Stems play, each on its own channel. If USB AUDIO carries fewer channels than the Stems need, the app says which channels won't play.",
      },
      MIX_STEP,
      {
        name: "Switch back to MAIN.",
        text: "Switch the channels back to their MAIN inputs. The app sent nothing to the WING, so there is nothing for it to restore.",
      },
    ],
  },
  after: [],
  faq: [
    {
      id: "switch",
      question: "Does SoundcheckPlayer switch a WING to USB?",
      answer:
        "No. SoundcheckPlayer doesn't switch a WING's inputs. It shows the hand-set list of channels to play on, and you patch their ALT inputs to USB Audio on the WING.",
    },
    {
      id: "tested",
      question: "Has it been run on a WING?",
      answer:
        "No, SoundcheckPlayer has not been run on a WING yet. It has been tested on a real XR18, from an iPhone and from a Mac.",
    },
    {
      id: "channels",
      question: "How many channels can it play into a WING?",
      answer:
        "The WING's USB carries up to 48 channels each way, set at SETUP > AUDIO > USB AUDIO. SoundcheckPlayer plays one Stem per channel, up to what the interface carries, and says which channels won't play past that.",
    },
    {
      id: "iphone",
      question: "Can I play into a WING from an iPhone?",
      answer:
        "SoundcheckPlayer runs on an iPhone, but Behringer doesn't name the iPhone for the WING's USB audio, and there is no report of one working. Try yours before a show.",
    },
    getItEntry(),
  ],
  sources: [
    {
      text: "Behringer WING series User Manual, firmware 3.1",
      href: "https://cdn-media.empowertribe.com/25951c6f808c0a79abc407c07d5639d1/User-Manual_WING-series_2025-10-20.pdf",
      covers: "USB AUDIO, the audio clock, ROUTING > CHANNELS with MAIN and ALT, and INPUT SELECT.",
    },
    {
      text: "Behringer WING Quick Start Guide",
      href: "https://cdn-media.empowertribe.com/c5ff61e785861bc4f4fe7bec6839f7ed/BE_0603-AFC_WING_QSG_Multi-Language.pdf",
      covers: "the rear USB port, and ejecting the WING when it shows as a USB disk.",
    },
    {
      text: "Behringer WING product page",
      href: "https://www.behringer.com/en/products/0603-AEN",
      covers: "48 x 48 USB audio.",
    },
    {
      text: "behringer.world forum thread on the WING's USB audio with no driver",
      href: "https://behringer.world/viewtopic.php?p=13151",
      covers: "the Mac report and the differing iPad reports (users, not Behringer).",
    },
    {
      text: "SoundcheckPlayer's source code",
      href: "https://github.com/ericdahl-dev/SoundcheckPlayer",
      covers: "the app's wording and the hand-set list.",
    },
  ],
  smallPrint: [
    '"virtual soundcheck" is used here only to describe playing a recording back through a Mixer. SoundcheckPlayer is not affiliated with Yamaha.',
    "SoundcheckPlayer is not affiliated with or endorsed by Behringer or Music Tribe. WING, WING COMPACT and WING RACK are trademarks of their owners and are named only to describe compatibility.",
  ],
};
