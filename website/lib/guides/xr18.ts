import { type Guide, getItEntry } from "@/lib/guide";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, MIX_STEP, PICK_STEP } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/xr18: a virtual soundcheck on a Behringer XR18 or Midas MR18. These are the steps that were on
// /virtual-soundcheck until it became the guide for any Mixer (Eric, 2026-12-05).
//
// Rules for this file (as for lib/virtualSoundcheck.ts):
// - Real-hardware testing (Eric, 2026-12-03): the XR18 only, from an iPhone and from a Mac. The MR18 is switched the
//   same way (the same X Air driver, App/MixerRouting.swift) but has not been run, and neither has an iPad: say "not
//   tested" for the MR18 and "not confirmed" for the iPad.
// - App words are quoted from the app. Mixer-side facts come from Behringer's and Midas's manuals (SOURCES below), as
//   read for ShowRecorder's XR18 recording guide (ShowRecorder website/app/guides/record/xr18/content.mdx).
// - Capitalize the glossary words (GLOSSARY.md): Stem, Take, Show, Marker, Mixer, Folder of Stems.

const CAMPAIGN = "virtual-soundcheck-xr18";

export const XR18_GUIDE: Guide = {
  path: "/virtual-soundcheck/xr18",
  title: "XR18 and MR18 virtual soundcheck from iPhone or Mac",
  description:
    "Play a show's Stems into a Behringer XR18 or Midas MR18 over USB from an iPhone or Mac. SoundcheckPlayer switches the channels to USB and back.",
  lead: "SoundcheckPlayer plays a multitrack into an XR18 or MR18 over USB, each Stem on its own channel. It switches those channels to USB for you, after it asks, and Restore puts them back.",
  intro: [
    "It has been tested on a real XR18, from an iPhone and from a Mac. The MR18 is switched the same way, but it has not been tested on real hardware yet. Playing from an iPad has not been confirmed on real hardware yet.",
    "For any other Mixer, see [How to do a virtual soundcheck](/virtual-soundcheck).",
  ],
  before: [
    {
      id: "need",
      heading: "What you need",
      paragraphs: [],
      bullets: [
        "A Behringer XR18 (or X18) or a Midas MR18. Each sends and takes 18 channels over USB. The smaller XR12, XR16 and MR12 have no USB audio interface, so they can't play a multitrack back.",
        "An iPhone with iOS 26 or a Mac with macOS 26, with SoundcheckPlayer.",
        "A cable to the Mixer's USB port, which is type B. A USB-C iPhone needs a USB-C to USB-B cable.",
        "The Mixer's network: the iPhone or Mac joins it, so the app can switch the channels. The audio itself goes over the USB cable.",
        "A multitrack: a ShowRecorder Take, or a Folder of Stems exported from a DAW.",
      ],
    },
  ],
  // Sources, step by step: as in lib/virtualSoundcheck.ts for the shared steps, and
  // Set up the Mixer: App/ContentView.swift `MixerAddressSections`, App/MixerRouting.swift (`addressHeading`,
  //    `xr18WiFi`, `findMixers`).
  // Connect: the 18 x 18 and 2 x 2 modes are in Behringer's manual (Setup > Audio/MIDI).
  // Press Play: App/ContentView.swift `StartDialog`; Packages/SoundcheckKit/Sources/MixerSwitch/SwitchWording.swift.
  // Restore: App/ContentView.swift `RestoreBanner`, App/MixerRouting.swift (`pendingLine`, `restore`; the pending
  //    switch is saved, so Restore is offered at the next launch), App/MixerInputsSections.swift ("AD gain is shown
  //    only, never changed").
  howTo: {
    id: "how",
    title: "How to do a virtual soundcheck on an XR18 or MR18",
    intro: [],
    steps: [
      {
        name: "Get your multitrack.",
        text: `Record the show with ShowRecorder ([how to record an XR18](${showRecorderLink("/guides/record/xr18", CAMPAIGN)})), or export one Stem per channel from your DAW ([where the multitrack comes from](/virtual-soundcheck#source)).`,
      },
      CHOOSE_FOLDER_STEP,
      PICK_STEP,
      {
        name: "Set up the Mixer.",
        text: 'In Settings, under the Mixer\'s heading ("X-Air mixer (XR18, MR18)", or "Mixer (XR18, MR18; X32 and M32 in testing)" in an iPhone or iPad beta build), use "Find mixers", "On the XR18\'s own Wi-Fi? Use 192.168.1.1", or type the Mixer\'s address. The iPhone or Mac must be on the Mixer\'s network.',
      },
      {
        name: "Connect to the Mixer's USB port.",
        text: "Plug the iPhone or Mac into the Mixer's USB port. On the Mixer, Setup > Audio/MIDI should be at 18 x 18: the 2 x 2 mode carries only 2 channels.",
      },
      {
        name: "Press Play.",
        text: 'The app names the channels it will play on and asks to switch them to USB: "Those channels will play the Stems instead of their inputs until you press Restore. Restore shows whenever playback is paused or stopped." Choose "Switch and play", "Play without switching" or "Cancel".',
      },
      MIX_STEP,
      {
        name: "Restore.",
        text: "When you stop, a banner says which channels are still on USB. [Restore](/support#restore) puts them back the way they were. If the app was closed in between, Restore is offered again the next time it opens. SoundcheckPlayer never changes preamp gain.",
      },
    ],
  },
  after: [
    {
      id: "by-hand",
      heading: "Switching by hand instead",
      paragraphs: [
        'To switch the channels yourself, choose "Play without switching" when the app asks, or leave the Mixer\'s address empty. With no address, the app sends nothing to the Mixer and lists the channels to switch under "Set these to USB on the mixer".',
        "In X AIR Edit, a channel's USB button makes it play the USB return instead of its analog input. In the X AIR app on a phone or tablet, use the channel's Mic/USB switch. Switch the same channels back when you are done.",
      ],
    },
    {
      id: "gain",
      heading: "Gain and trim",
      paragraphs: [
        "The analog Mic Gain and the digital USB Trim are set separately on the Mixer, and a channel plays one source at a time. SoundcheckPlayer shows the AD gain but never changes it.",
      ],
    },
    {
      id: "mr18",
      heading: "The MR18",
      paragraphs: [
        "The Midas MR18 is Midas's version of the XR18, with 18 x 18 USB on a type B port. SoundcheckPlayer switches it the same way as an XR18. It has not been tested on a real MR18 yet.",
      ],
    },
  ],
  faq: [
    {
      id: "xr18",
      question: "How do I do a virtual soundcheck on an XR18?",
      answer:
        "Record every channel, or export Stems from a DAW. In SoundcheckPlayer, choose the folder and a Take, set the XR18's address in Settings, connect to its USB port and press Play. The app asks, then switches those channels to USB, and Restore puts them back when you are done.",
    },
    {
      id: "mr18",
      question: "Does it work with an MR18?",
      answer:
        "SoundcheckPlayer is built to switch an MR18 to USB and back the same way as an XR18. The MR18 has not been tested on real hardware yet; the XR18 has.",
    },
    // Behringer's manual (SOURCES): "the X18 and XR18 feature an 18x18 USB audio/MIDI interface, and the XR12 and XR16
    // allow 2-track stereo recording", to a flash drive on a type A port (ShowRecorder
    // docs/research/mixer-recording/xr12-xr16-mr12.md).
    {
      id: "xr12-xr16",
      question: "Can I do a virtual soundcheck with an XR12 or XR16?",
      answer: `No. The XR12 and XR16 have no USB audio interface: they record only 2-track stereo to a USB flash drive, so they can't take a multitrack back over USB. A virtual soundcheck over USB needs an XR18, X18 or MR18. More in ShowRecorder's [XR12, XR16 and MR12 guide](${showRecorderLink("/guides/record/xr12-xr16-mr12", CAMPAIGN)}).`,
    },
    {
      id: "network",
      question: "Does the iPhone have to be on the XR18's network?",
      answer:
        "Only for the switch. The app switches the channels over the Mixer's network, so the iPhone or Mac has to be on it. The audio goes over the USB cable.",
    },
    {
      id: "by-hand",
      question: "Can I switch the channels myself?",
      answer:
        'Yes. Choose "Play without switching" when the app asks, or leave the Mixer\'s address empty and set the channels it lists to USB yourself.',
    },
    {
      id: "settings",
      question: "Will it change my Mixer's settings?",
      answer:
        "Only the channels it plays on, and only after it asks. Restore puts them back the way they were. It never changes preamp gain.",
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
      text: "Behringer X AIR XR18/X18/XR16/XR12 User Manual",
      href: "https://cdn-media.empowertribe.com/ffe0de45e14541f797928d639a8933b2/M_BE_0605-AAA_X-AIR_EN.pdf",
      covers: "18 channels each way over USB, the type B port, the 18 x 18 and 2 x 2 modes, the USB button, Mic Gain and USB Trim, and that the XR12 and XR16 have no USB audio interface.",
    },
    {
      text: "Midas M AIR MR18/MR12 User Manual",
      href: "https://cdn-media.empowertribe.com/f4e89140f9994eed93e4f2a4e086c578/M_MI_0605-AAF_MR18-MR12_EN.pdf",
      covers: "18 x 18 USB on a type B port.",
    },
    {
      text: "SoundcheckPlayer's source code",
      href: "https://github.com/ericdahl-dev/SoundcheckPlayer",
      covers: "the app's wording, what it switches and what it never changes.",
    },
  ],
  smallPrint: [
    '"virtual soundcheck" is used here only to describe playing a recording back through a Mixer. SoundcheckPlayer is not affiliated with Yamaha.',
    "SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, X AIR Edit, XR18, X18, XR16, XR12, MR18 and MR12 are trademarks of their owners and are named only to describe compatibility.",
  ],
};
