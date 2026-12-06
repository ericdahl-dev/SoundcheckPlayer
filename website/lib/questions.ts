import { AUDIO_FORMATS, TESTFLIGHT_URL } from "@/lib/site";

// The Questions block on the page: what people ask about the app, answered in a few plain sentences. The page
// (app/page.tsx) shows these exact strings and /llms.txt (lib/llms.ts) repeats them, so structured data built from
// this list would match what is shown.
//
// Rules for this file:
// - Every sentence restates something the page already says, or a fact noted beside it. No new claims: no mixer the
//   page doesn't name (the X32 and M32 only as the iPhone and iPad beta's, as the page says), and nothing about what comes later.
// - Real hardware (Eric, 2026-12-03): the app has been run on an XR18 only, from an iPhone and from a Mac. The MR18
//   is supported but has not been run, and neither has an iPad, so no answer says the app was run on either.
// - Requirements are what project.yml targets: iOS 26 (iPadOS 26 on an iPad) and macOS 26.
// - No price, and no word about the App Store: the app is in testing and neither is decided.
// - "virtual soundcheck" describes what the app does. It is never the app's name (Yamaha's trademark).
// - Answers are plain text.

export type Question = { q: string; a: string };

// The one-sentence answer to "what is SoundcheckPlayer?" (Eric, 2026-12-03: "virtual soundcheck" is what people
// search for, so it leads). /llms.txt opens with it and the first question answers with it. Each part is true of the
// app: iPhone, iPad and Mac (project.yml: iOS and macOS, device families 1 and 2), over USB, a Stem per channel.
export const SUMMARY =
  "SoundcheckPlayer is an iPhone, iPad and Mac app for a virtual soundcheck: it plays a multitrack back into your mixer over USB, each Stem on its own channel.";

export function questions(testflightUrl: string | null = TESTFLIGHT_URL): Question[] {
  return [
    {
      q: "What is SoundcheckPlayer?",
      a: SUMMARY,
    },
    {
      // The player and Mixer sections (Stems over USB, each on its own channel; switches to USB, Restore), the close
      // (in testing) and the real hardware noted above.
      q: "Can I run a virtual soundcheck on an XR18 or MR18 from an iPhone?",
      a: "Yes, that is what it is built for. It plays your Stems from the iPhone into the Mixer over USB, each on its own channel. It switches the channels it plays on to USB first, and Restore puts them back. It has been run on a real XR18, from an iPhone and from a Mac. The MR18 has not been run on real hardware yet. The app is in testing now.",
    },
    {
      // ShowRecorder: showrecorder.app ("records every USB Channel a mixer sends to its own file, on an iPhone or
      // iPad"). SoundcheckPlayer never records (this repo's CLAUDE.md and the spec, issue #1). Same maker: the footer.
      q: "What is the difference between ShowRecorder and SoundcheckPlayer?",
      a: "ShowRecorder records: every channel the Mixer sends over USB, each to its own file, on an iPhone or iPad. SoundcheckPlayer plays those Stems back into the Mixer, and it does not record. They are two separate apps from the same maker.",
    },
    {
      // From the Mixer section. X32 and M32: switched by blocks of 8 in Debug and TestFlight builds only
      // (X32SwitchAvailability, #104), checked against fakes and the mixer simulator, never a real desk.
      q: "Which Mixers does it work with?",
      a: "On an XR18 or MR18, SoundcheckPlayer switches the channels to USB for you. In the iPhone and iPad beta it switches an X32 or M32 too, in blocks of 8 inputs. That has not been run on a real desk yet. On other Mixers, the app shows a hand-set list of the channels to set to USB yourself.",
    },
    {
      // From the folders section; the formats are StemFolderScan.audioExtensions.
      q: "Do I need ShowRecorder to use SoundcheckPlayer?",
      a: `No. A multitrack export from your DAW works too. Pick a Folder of Stems in ${AUDIO_FORMATS}, at any common sample rate, and set which channel each Stem plays on.`,
    },
    {
      // From the "Get the beta" section, and the systems project.yml targets.
      q: "How do I get SoundcheckPlayer?",
      a: testflightUrl
        ? "It is in testing on iPhone, iPad and Mac. Get the beta on this page takes you to TestFlight to join. It needs iOS 26 or iPadOS 26, or macOS 26 on a Mac."
        : "It is in testing on iPhone, iPad and Mac. Leave your email on this page and you'll get the TestFlight invite when the public beta opens. It needs iOS 26 or iPadOS 26, or macOS 26 on a Mac.",
    },
  ];
}
