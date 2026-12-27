import { type Guide, getItEntry } from "@/lib/guide";
import { questions } from "@/lib/questions";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, MIX_STEP, PICK_STEP } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/iphone: a virtual soundcheck from an iPhone, with no laptop (Eric, 2026-12-05).
//
// Rules for this file:
// - Real-hardware testing: the XR18, from an iPhone and from a Mac (Eric, 2026-12-03), and a real MR18 (Eric,
//   2026-12-20; which device played into it is unknown, so never tie the MR18 to an iPhone or a Mac). The iPad says
//   "not confirmed". Name no iPhone model or connector: none was recorded with the test.
// - The requirements are project.yml's deployment targets (iOS 26, iPadOS 26, macOS 26).
// - What a phone can't do restates the main guide's comparison (lib/virtualSoundcheck.ts, COMPARISON): it only plays.
// - "Which Mixers" is the home page's answer, word for word (lib/questions.ts).
// - Preview: lib/faq.ts "preview" (App/PreviewEngine; every Stem to stereo on the speaker or headphones).

const CAMPAIGN = "virtual-soundcheck-iphone";

const whichMixers = questions().find((q) => q.q === "Which Mixers does it work with?")?.a ?? "";

export const IPHONE_GUIDE: Guide = {
  path: "/virtual-soundcheck/iphone",
  title: "A virtual soundcheck on an iPhone, without a laptop",
  searchTitle: "Virtual soundcheck on an iPhone, without a laptop",
  description:
    "Play a show's multitrack into the Mixer from an iPhone, with no laptop and no DAW. Each Stem on its own channel over USB. What you need, step by step.",
  lead: "A laptop with a DAW is the usual way to play a show back into the Mixer. SoundcheckPlayer does the playback from an iPhone instead: the Stems go into the Mixer over USB, each on its own channel.",
  intro: [
    "It has been tested on a real XR18, from an iPhone and from a Mac, and on a real MR18. Playing from an iPad has not been confirmed on real hardware yet.",
  ],
  before: [
    {
      id: "why",
      heading: "Why a phone",
      paragraphs: [
        `The phone is already in your pocket at the gig. [ShowRecorder](${showRecorderLink("/", CAMPAIGN)}), a separate app from the same maker, records every channel the Mixer sends over USB on an iPhone or iPad. SoundcheckPlayer plays those Stems back. There is no laptop to set up at front of house.`,
        "Preview mixes every Stem to stereo, so you can hear a whole Take on the phone speaker or headphones with no Mixer plugged in. Use it to learn the songs and find your Markers before the gig.",
      ],
    },
    {
      id: "need",
      heading: "What you need",
      paragraphs: [],
      bullets: [
        "An iPhone with iOS 26, with SoundcheckPlayer.",
        "A cable from the iPhone to the Mixer's USB port. The XR18 and MR18 have a type B port, so a USB-C iPhone needs a USB-C to USB-B cable.",
        "A Mixer that takes audio back over USB, one channel per Stem. On an XR18 or MR18 the app switches the channels for you; on another Mixer it shows a hand-set list.",
        "The multitrack where the iPhone's folder picker can reach it: a ShowRecorder Take, or a Folder of Stems exported from a DAW.",
      ],
    },
  ],
  howTo: {
    id: "how",
    title: "How to do a virtual soundcheck from an iPhone",
    intro: [],
    steps: [
      {
        name: "Get your multitrack.",
        text: "Record the show with ShowRecorder on the iPhone, or export one Stem per channel from your DAW ([where the multitrack comes from](/virtual-soundcheck#source)).",
      },
      CHOOSE_FOLDER_STEP,
      PICK_STEP,
      {
        name: "Learn the show on the way.",
        text: "With no Mixer plugged in, Preview plays the whole Take on the phone speaker or headphones. Find the songs and Markers you want to work on.",
      },
      {
        name: "Plug the iPhone into the Mixer.",
        text: "Plug the iPhone into the Mixer's USB port. On an XR18 or MR18, also set the Mixer's address in Settings, with the iPhone on the Mixer's network ([the XR18 and MR18 guide](/virtual-soundcheck/xr18)).",
      },
      {
        name: "Put the channels on USB.",
        text: "On an XR18 or MR18, the app asks when you press Play, then switches the channels it plays on. On another Mixer, set the channels from the hand-set list to USB yourself ([guides by Mixer](/virtual-soundcheck#guides)).",
      },
      MIX_STEP,
      {
        name: "Put the inputs back.",
        text: "On an XR18 or MR18, Restore puts the channels back the way they were. On another Mixer, set them back to their inputs yourself.",
      },
    ],
  },
  after: [
    {
      id: "cant",
      heading: "What a phone can't do",
      paragraphs: [
        "A laptop with a DAW can do much more. SoundcheckPlayer does one job: it plays. It doesn't record, edit, loop or run plugins, and it does no mixing in the app. The main guide [compares the two](/virtual-soundcheck#compare).",
        "If the Mixer has fewer USB channels than the Stems need, the channels past them won't play, and the app says which.",
      ],
    },
    {
      id: "mac",
      heading: "The same app on a Mac",
      paragraphs: [
        "The same app runs on a Mac with macOS 26, with the same steps, and it has been tested from a Mac on a real XR18. It runs on an iPad with iPadOS 26 too. Playing from an iPad has not been confirmed on real hardware yet.",
      ],
    },
  ],
  faq: [
    {
      id: "laptop",
      question: "Can I do a virtual soundcheck without a laptop?",
      answer: "Yes. With SoundcheckPlayer, an iPhone with iOS 26 plays the Stems into the Mixer over USB.",
    },
    {
      id: "mixers",
      question: "Which Mixers does it work with?",
      answer: whichMixers,
    },
    {
      id: "record",
      question: "Can the same iPhone record the show?",
      answer:
        "Yes, with ShowRecorder, a separate app from the same maker. SoundcheckPlayer itself does not record; it plays what ShowRecorder or a DAW made.",
    },
    {
      id: "ipad",
      question: "Can I use an iPad?",
      answer:
        "SoundcheckPlayer runs on an iPad with iPadOS 26, and the steps are the same as on an iPhone. Playing from an iPad has not been confirmed on real hardware yet.",
    },
    getItEntry(),
  ],
  sources: [
    {
      text: "SoundcheckPlayer's source code",
      href: "https://github.com/ericdahl-dev/SoundcheckPlayer",
      covers: "the systems it runs on, Preview, the switch and the hand-set list.",
    },
    {
      text: "Behringer X AIR XR18/X18/XR16/XR12 User Manual",
      href: "https://cdn-media.empowertribe.com/ffe0de45e14541f797928d639a8933b2/M_BE_0605-AAA_X-AIR_EN.pdf",
      covers: "the XR18's type B USB port.",
    },
    {
      text: "ShowRecorder",
      href: showRecorderLink("/", CAMPAIGN),
      covers: "recording every USB channel on an iPhone or iPad.",
    },
  ],
  smallPrint: [
    '"virtual soundcheck" is used here only to describe playing a recording back through a Mixer. SoundcheckPlayer is not affiliated with Yamaha.',
    "SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas or Music Tribe. XR18, MR18, X32 and M32 are trademarks of their owners and are named only to describe compatibility.",
  ],
};
