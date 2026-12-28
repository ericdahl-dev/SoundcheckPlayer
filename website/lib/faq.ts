// The questions and answers on /support, as plain text so they can also be marked up as structured data.
//
// Rules for this list:
// - Say only what the app does today, checked in the app's code, the glossary, ADR 0001 and the spec (issue #1).
// - Real-hardware testing so far: the XR18, from an iPhone and from a Mac (Eric, 2026-12-03), and a real MR18 (Eric,
//   2026-12-20). Which device played into the MR18 is unknown, so no sentence ties the MR18 to an iPhone or a Mac.
//   An iPad has not been run, so nothing says it was tested.
// - Switching exists for the X Air Mixers, and in the iPhone and iPad beta for the X32 and M32 by blocks of 8
//   (X32SwitchAvailability: Debug and TestFlight builds; a Mac's TestFlight build can't be told from its receipt, so
//   only iOS), not yet run on a real desk. Name no other mixer and promise nothing that is not built.
// - Answers the guides already give link to them (`link`) instead of repeating them.
// - The system versions are project.yml's deployment targets (iOS 26.0, macOS 26.0).
// - No price: none is decided.
// - Keep it in step with the home page (app/page.tsx) and /llms.txt (lib/llms.ts).

import { AUDIO_FORMATS, TESTFLIGHT_URL, betaCta } from "@/lib/site";

// `link`, when set, is a link the page draws around those exact words of the answer; the text stays the same.
export type FaqEntry = { id: string; question: string; answer: string[]; link?: { text: string; href: string } };

// The list, with "How do I get it?" following betaCta() in lib/site.ts: the public TestFlight link once there is one,
// the email sign-up on the home page until then.
export function supportFaq(testflightUrl: string | null = TESTFLIGHT_URL): FaqEntry[] {
  const cta = betaCta(testflightUrl);
  const get = cta.testflight
    ? {
        link: { text: "Join the public beta on TestFlight", href: cta.href },
        answer: "SoundcheckPlayer is in testing on iPhone, iPad and Mac. Join the public beta on TestFlight.",
      }
    : {
        link: { text: "Leave your email on the home page", href: `/${cta.href}` },
        answer:
          "SoundcheckPlayer is in testing on iPhone, iPad and Mac. Leave your email on the home page and you'll get the TestFlight invite when the public beta opens.",
      };
  return [
    // The picker chooses a folder (App/ContentView.swift, `.fileImporter(allowedContentTypes: [.folder])`). The
    // grayed-out files and the Open button come from a tester's report on an iPhone (2026-12-03), not a device check.
    // Which folders open is read in the code (#143, #149, #150): ShowRecorder's folder, its "Shows" folder or a Drive
    // folder of Shows lists the Shows; one Show's folder lists its Takes; one Take's folder lists that Take
    // (ShowTakes/ShowRecorderFolder.swift). A folder of audio files or a folder of such folders lists under Stems
    // (StemFolder/StemFolderScan.swift).
    {
      id: "one-file",
      question: "I can only select one file",
      answer: [
        "You choose a folder, not a file. On an iPhone or iPad, tap Choose folder, go to the folder, then tap Open at the top. Files look grayed out in the picker; that's normal.",
        "For a ShowRecorder recording, any of these works: the ShowRecorder folder under On My iPhone or On My iPad, or its Drive folder; one Show; or one Take.",
        "For Stems from a DAW, choose the folder the audio files are in, or a folder of such folders.",
      ],
      link: { text: "Stems from a DAW", href: "/virtual-soundcheck/export-stems-from-daw" },
    },
    {
      id: "formats",
      question: "Which audio files can it play?",
      answer: [
        `A Take recorded with ShowRecorder, or a Folder of Stems, such as a multitrack export from a DAW, in ${AUDIO_FORMATS}, at any common sample rate. If the files are at a different sample rate from the Mixer, SoundcheckPlayer converts them as it plays; it does not change the Mixer's sample rate. The file names it reads are in the guide, under Where the multitrack comes from.`,
      ],
      link: { text: "Where the multitrack comes from", href: "/virtual-soundcheck#source" },
    },
    {
      id: "x-air",
      question: "How does it switch an X Air Mixer to USB?",
      answer: [
        "Enter the address of your X Air Mixer (XR18 or MR18) in the app, or use Find mixers while you are on the Mixer's network. When you press Play, the app reads the Mixer and asks before it switches the channels it plays on to USB.",
        "Nothing is switched until you agree, and you can choose to play without switching. The XR18 and MR18 guide has every step.",
      ],
      link: { text: "The XR18 and MR18 guide", href: "/virtual-soundcheck/xr18" },
    },
    {
      id: "restore",
      question: "What does Restore do?",
      answer: [
        "Restore puts the inputs the app switched back the way it read them before the switch.",
        "The app remembers that a Restore is waiting, so it is still offered after the app has been closed and opened again. If the Mixer does not confirm the change, the app says so and keeps offering Restore.",
      ],
    },
    {
      id: "tested",
      question: "Which Mixers has it been tested with?",
      answer: [
        "So far SoundcheckPlayer has been tested on real hardware with the XR18, playing from an iPhone and from a Mac. It has also been tested on a real MR18. Playing from an iPad has not been confirmed on real hardware yet.",
        "On an XR18 or MR18 the app switches the channels to USB for you. It switches an X32 or M32 too, in blocks of 8 inputs, but only in the iPhone and iPad beta, and that has not been run on a real desk yet. For any other Mixer, leave the Mixer address empty: the app switches nothing and shows a hand-set list.",
      ],
    },
    {
      id: "hand-set",
      question: "What is the hand-set list?",
      answer: [
        "With no Mixer set up in the app, SoundcheckPlayer sends nothing to the Mixer. It shows a hand-set list: the channels to set to their USB return on the Mixer, with a stereo Stem shown as a pair. Switch them yourself, then play.",
      ],
    },
    {
      id: "channels",
      question: "Where are the channels I set saved?",
      answer: [
        "You can set which channel each Stem plays on. The app keeps your choices, and also saves them as a small file named SoundcheckPlayer.json in the folder itself, so they follow the folder to another iPhone, iPad or Mac.",
        "It is the only file the app writes into a folder it plays. If you rename a Stem's file, that Stem goes back to its automatic channel.",
      ],
    },
    {
      id: "preview",
      question: "What is Preview for?",
      answer: [
        "Preview mixes every Stem to stereo, so you can hear a whole Take on the phone speaker or headphones with no Mixer plugged in. Use it to learn the songs and find your Markers before the gig.",
      ],
    },
    {
      id: "record",
      question: "Does SoundcheckPlayer record?",
      answer: ["No. SoundcheckPlayer plays and does not record. The recorder is ShowRecorder, a separate app from the same developer."],
    },
    {
      id: "requirements",
      question: "What does it need?",
      answer: ["An iPhone with iOS 26, an iPad with iPadOS 26, or a Mac with macOS 26."],
    },
    {
      id: "get",
      question: "How do I get it?",
      answer: [get.answer],
      link: get.link,
    },
  ];
}

export const FAQ: FaqEntry[] = supportFaq();
