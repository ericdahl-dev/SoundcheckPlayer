import { type Guide, getItEntry } from "@/lib/guide";
import { showRecorderLink } from "@/lib/site";
import { CHOOSE_FOLDER_STEP, MIX_STEP, PICK_STEP } from "@/lib/virtualSoundcheck";

// /virtual-soundcheck/x32: a virtual soundcheck on a Behringer X32 or Midas M32 (Eric, 2026-12-05: publish now).
//
// Rules for this file:
// - Today the app shows the hand-set list for these desks, and you switch the card blocks on the desk yourself.
// - Switching an X32 or M32 is in the iPhone and iPad beta only: X32SwitchAvailability is Debug and TestFlight (#104),
//   and TestFlightBuild.isThisBuild reads the receipt on iOS only (false on a Mac), so a Mac beta shows the hand-set
//   list. Every mention of the beta says "iPhone and iPad". It has been checked against fakes and the simulator scene, never a real desk. Every mention says so. Nothing on this page has
//   been run on a real X32 or M32, so nothing here is called tested.
// - App words are quoted from the app: App/PlayerScreen.swift ("Set these to USB on the mixer"),
//   App/MixerRouting.swift (`addressHeading`), Packages/SoundcheckKit/Sources/MixerSwitch/SwitchWording.swift
//   (`detail` for a block switch).
// - Mixer-side facts come from Behringer's and Midas's documents (sources below), as read for ShowRecorder's X32 and
//   M32 recording guides (ShowRecorder website/app/guides/record/x32 and m32/content.mdx). Where only the X32's
//   documents say a thing, the page says so.

const CAMPAIGN = "virtual-soundcheck-x32";

export const X32_GUIDE: Guide = {
  path: "/virtual-soundcheck/x32",
  title: "X32 and M32 virtual soundcheck from iPhone or Mac",
  description:
    "Play a show's Stems into a Behringer X32 or Midas M32 through its USB card. SoundcheckPlayer lists the channels to put on the card. Step by step.",
  lead: "SoundcheckPlayer plays a multitrack into an X32 or M32 through the desk's USB card, each Stem on its own channel. It shows a hand-set list of the channels to put on the card, and you set them on the desk.",
  intro: [
    "Switching those channels for you is in the iPhone and iPad beta, and it has not been run on a real X32 or M32 yet, only against a simulated desk. SoundcheckPlayer has been tested on a real XR18, from an iPhone and from a Mac.",
    "For any other Mixer, see [How to do a virtual soundcheck](/virtual-soundcheck).",
  ],
  before: [
    {
      id: "need",
      heading: "What you need",
      paragraphs: [],
      bullets: [
        "A Behringer X32 or Midas M32 with a USB card in its expansion slot: an X-USB or X-LIVE in an X32, a DN32-USB or DN32-LIVE in an M32. Without a card, the desk sends and takes no multitrack over USB.",
        "An iPhone with iOS 26 or a Mac with macOS 26, with SoundcheckPlayer. Behringer says its X32 cards need no driver on a Mac. Neither Behringer nor Midas documents iPhone or iPad audio from these cards, and it has not been confirmed.",
        "A cable from the iPhone or Mac to the USB port on the card.",
        "A multitrack: a ShowRecorder Take, or a Folder of Stems exported from a DAW.",
      ],
    },
    {
      id: "blocks",
      heading: "The desk switches inputs in blocks of 8",
      paragraphs: [
        "On the ROUTING home tab, the channel inputs are set in blocks of 8, such as Card 1-8 and Card 9-16. To play Stems on channels 1-12, put both blocks on the card: channels 13-16 then take the card too, where nothing plays.",
        "In 16/16 mode, Behringer's suggested overdub setup on the X32 puts the 16 live inputs on channels 1-16 and the card returns on channels 17-32.",
      ],
    },
  ],
  // Sources, step by step: as in lib/virtualSoundcheck.ts for the shared steps, and
  // Card count: X32 manual (Setup > Card, 32/32, 8/8, 2/2); the DN32-USB is 32 x 32 (the M32 manual).
  // Which channels: App/PlayerScreen.swift (the hand-set list), PlayerChips.swift ("won't play").
  // Card blocks and trim: X32 manual (ROUTING home, card blocks; gain becomes a digital trim of plus or minus 12 dB,
  //    preamp gain at Setup > Preamps). The M32 manual has the same routing tab; it doesn't state the trim.
  howTo: {
    id: "how",
    title: "How to do a virtual soundcheck on an X32 or M32",
    intro: [],
    steps: [
      {
        name: "Get your multitrack.",
        text: `Record the show with ShowRecorder ([how to record an X32](${showRecorderLink("/guides/record/x32", CAMPAIGN)}) or [an M32](${showRecorderLink("/guides/record/m32", CAMPAIGN)})), or export one Stem per channel from your DAW ([where the multitrack comes from](/virtual-soundcheck#source)).`,
      },
      CHOOSE_FOLDER_STEP,
      PICK_STEP,
      {
        name: "Set the card's channel count.",
        text: "On the desk, Setup > Card sets how many channels the card carries. Set it to cover every Stem, such as 32/32: a card left at 8/8 or 2/2 carries only 8 or 2. The DN32-USB is always 32 x 32.",
      },
      {
        name: "Connect to the card's USB port.",
        text: "Plug the iPhone or Mac into the USB port on the desk's card.",
      },
      {
        name: "See which channels to switch.",
        text: 'Leave the Mixer\'s address empty in Settings. SoundcheckPlayer then sends nothing to the desk and shows the hand-set list: the channels to switch, under "Set these to USB on the mixer".',
      },
      {
        name: "Put those channels on the card.",
        text: "On the ROUTING home tab, set each block those channels are in to its card block: Card 1-8, Card 9-16 and so on. On an X32, a card channel's gain knob becomes a digital trim of plus or minus 12 dB, and preamp gain moves to Setup > Preamps.",
      },
      {
        name: "Press Play.",
        text: "The Stems play, each on its own channel. If the card carries fewer channels than the Stems need, the app says which channels won't play.",
      },
      MIX_STEP,
      {
        name: "Put the inputs back.",
        text: "Set the same blocks back to the inputs they had before. With no address set, the app sent nothing to the desk, so there is nothing for it to restore.",
      },
    ],
  },
  after: [
    {
      id: "beta",
      heading: "Switching in the iPhone and iPad beta",
      paragraphs: [
        'In the iPhone and iPad beta, SoundcheckPlayer can switch an X32 or M32 itself. In Settings, the Mixer\'s heading reads "Mixer (XR18, MR18; X32 and M32 in testing)". Type the desk\'s address there, and when you press Play the app asks first: "This mixer switches its inputs in blocks of 8. Every channel named here switches, also the ones nothing plays on, and takes USB instead of its input until you press Restore." Restore puts the blocks back.',
        "This switching has not been run on a real X32 or M32 yet, only against a simulated desk. Until it has, the hand-set list is the sure way. On a Mac, the beta shows the hand-set list, the same as the App Store app.",
      ],
    },
    {
      id: "x-live",
      heading: "X-LIVE Record and Play presets",
      paragraphs: [
        "With an X-LIVE card, the X32's ROUTING home tab also has Record and Play input presets. Pick Record or Play with the 6th encoder, then switch between them at Setup > Card under Channel Routing, or set Automatic to follow the transport. The M32 LIVE guide doesn't describe these presets.",
      ],
    },
  ],
  faq: [
    {
      id: "switch",
      question: "Does SoundcheckPlayer switch an X32 to USB?",
      answer:
        "In the iPhone and iPad beta it can, in blocks of 8 inputs, after it asks, and Restore puts them back. That has not been run on a real desk yet. Without it, the app shows the hand-set list of channels to put on the card yourself.",
    },
    {
      id: "m32",
      question: "Does it work with an M32?",
      answer:
        "The M32 shares the X32's routing, and SoundcheckPlayer treats the two the same: the hand-set list, and switching in the iPhone and iPad beta. It has not been run on a real M32 or X32 yet.",
    },
    {
      id: "card",
      question: "Do I need a card in the X32?",
      answer:
        "Yes. The X32 and M32 send and take a multitrack over USB only through a card in the expansion slot: an X-USB or X-LIVE in an X32, a DN32-USB or DN32-LIVE in an M32.",
    },
    {
      id: "iphone",
      question: "Can I play into an X32 from an iPhone?",
      answer:
        "SoundcheckPlayer runs on an iPhone, but neither Behringer nor Midas documents iPhone audio from these cards, and it has not been confirmed. Behringer says the X32 cards need no driver on a Mac.",
    },
    {
      id: "settings",
      question: "Will it change my desk's settings?",
      answer:
        "Not with the hand-set list: the app sends nothing to the desk, and you switch the blocks yourself. With switching in the iPhone and iPad beta, it changes only the blocks it names, after it asks, and Restore puts them back. That switching has not been run on a real desk yet.",
    },
    getItEntry(),
  ],
  sources: [
    {
      text: "Behringer X32 preliminary user manual",
      href: "https://cdn-media.empowertribe.com/e452c7959c0d4002908c23044a9558a7/8849399545886.pdf",
      covers: "the ROUTING home tab and its card blocks, Setup > Card, the digital trim on a card channel and Setup > Preamps.",
    },
    {
      text: "Behringer X-LIVE Quick Start Guide",
      href: "https://cdn-media.empowertribe.com/2d70beac1fae4381ad62fe8a432ff6fd/QSG_BE_0606-ABU_X-LIVE_WW.pdf",
      covers: "the X-LIVE card, and its Record and Play presets.",
    },
    {
      text: "Behringer X-USB Interface Operation Guide",
      href: "https://cdn-media.empowertribe.com/651b847b3f4443c2b64487af85e1d74a/8849630134302.pdf",
      covers: "the X-USB card, and that it needs no driver on a Mac.",
    },
    {
      text: "Midas M32 User Manual",
      href: "https://cdn-media.empowertribe.com/5a30d52258104865a4392b99550ee1f9/M32_M_EN.pdf",
      covers: "the M32's routing tabs and card blocks, and that the DN32-USB card is 32 x 32.",
    },
    {
      text: "Midas M32 LIVE Quick Start Guide",
      href: "https://cdn-media.empowertribe.com/019427b1584f42aab500bf0dc082ace5/QSG_MI_0603-AEO_M32%20LIVE.pdf",
      covers: "the DN32-LIVE card and Setup > Card on the M32.",
    },
    {
      text: "SoundcheckPlayer's source code",
      href: "https://github.com/ericdahl-dev/SoundcheckPlayer",
      covers: "the app's wording, the hand-set list, and the switching that is in the iPhone and iPad beta.",
    },
  ],
  smallPrint: [
    '"virtual soundcheck" is used here only to describe playing a recording back through a Mixer. SoundcheckPlayer is not affiliated with Yamaha.',
    "SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas, Klark Teknik or Music Tribe. X32, M32, X-USB, X-LIVE, DN32-USB and DN32-LIVE are trademarks of their owners and are named only to describe compatibility.",
  ],
};
