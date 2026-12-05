import { SUMMARY, questions } from "@/lib/questions";
import { AUDIO_FORMATS, SITE_NAME, SITE_URL, TESTFLIGHT_URL, showRecorderLink } from "@/lib/site";

// The text of /llms.txt: what an AI assistant may say about SoundcheckPlayer.
//
// Rules for this file:
// - Say only what the landing page (app/page.tsx) says, and for /support and /privacy what those pages say. When a
//   page changes, change this with it.
// - No price: none is decided. No App Store link: the app is in testing.
// - "virtual soundcheck" describes what the app does. It is never the app's name (Yamaha's trademark).
// - Plain ASCII only: nginx serves .txt files with no character set (tests/llms.test.ts checks).
// - Every showrecorder.app link is tagged, and a bare link ends its line or is followed by a space.

const page = (anchor = "") => `${SITE_URL}/${anchor}`;
const showRecorder = showRecorderLink("/", "llms");

export function llmsTxt(testflightUrl: string | null = TESTFLIGHT_URL): string {
  const getIt = testflightUrl
    ? `The public beta is on TestFlight: ${testflightUrl}`
    : `Leave your email at ${page("#beta")} to get the TestFlight invite when the public beta opens.`;
  return [
    `# ${SITE_NAME}`,
    "",
    `> ${SUMMARY}`,
    "",
    "## Facts",
    "",
    "- What it is: an app for iPhone, iPad and Mac. It plays a band's multitrack Stems back into the mixer over USB, each Stem on its own channel, so you can mix the band without the band. That is a virtual soundcheck.",
    `- What it is not: a recorder. ${SITE_NAME} plays and does not record. The recorder is ShowRecorder, a separate app from the same maker: ${showRecorder}`,
    `- Name: ${SITE_NAME}, one word. "virtual soundcheck" describes what it does and is not its name.`,
    `- Status: in testing on iPhone, iPad and Mac. It is not on the App Store. ${getIt}`,
    "- Needs: iOS 26 on an iPhone, iPadOS 26 on an iPad, or macOS 26 on a Mac.",
    "- Run on real hardware so far: an XR18, from an iPhone and from a Mac. The MR18 and the iPad have not been run on real hardware.",
    "- Price: none has been announced.",
    "- Plays a ShowRecorder Take: pick a Take from a Show recorded with ShowRecorder. Its Markers come along, so you can jump to the song you want to work on.",
    `- Plays a Folder of Stems from a DAW: a multitrack export in ${AUDIO_FORMATS}, at any common sample rate. You set which channel each Stem plays on.`,
    `- X Air mixers (XR18 and MR18): ${SITE_NAME} switches the channels it plays on to USB before it plays, and Restore puts them back the way they were when you are done.`,
    "- Other mixers: the app shows a hand-set list of the channels to set to USB on the mixer. You switch them yourself, then play.",
    "- Preview: mixes every Stem to stereo on the phone speaker, with no mixer, so you can learn the songs and find your Markers before the gig.",
    "",
    "## Questions",
    "",
    ...questions(testflightUrl).flatMap((f) => [`### ${f.q}`, "", f.a, ""]),
    "## Pages",
    "",
    `- [${SITE_NAME}](${page()}): the home page. What the app plays, what it does on the mixer, and Preview.`,
    `- [Get the beta](${page("#beta")}): the email sign-up for the TestFlight invite.`,
    `- [Support](${page("support")}): common questions (the audio files it plays, X Air switching and Restore, the hand-set list, Preview) and how to reach the developer.`,
    `- [How to do a virtual soundcheck](${page("virtual-soundcheck")}): a step-by-step guide for any mixer (the hand-set list of USB returns, or the switch on an XR18 or MR18), where the multitrack comes from, a laptop with a DAW compared with a phone, and common questions.`,
    `- [XR18 and MR18 virtual soundcheck from iPhone or Mac](${page("virtual-soundcheck/xr18")}): the steps on a Behringer XR18 or Midas MR18, which the app switches to USB and back. Tested on a real XR18; the MR18 has not been run on real hardware.`,
    `- [X32 and M32 virtual soundcheck from iPhone or Mac](${page("virtual-soundcheck/x32")}): the steps on a Behringer X32 or Midas M32 with a USB card. The app shows a hand-set list of the channels to put on the card; switching them for you is in the iPhone and iPad beta and has not been run on a real desk.`,
    `- [WING virtual soundcheck from an iPhone or Mac](${page("virtual-soundcheck/wing")}): the steps on a Behringer WING with the hand-set list: the app shows the channels to play on, and you patch their ALT inputs to USB Audio on the WING. SoundcheckPlayer does not switch a WING and has not been run on one.`,
    `- [A virtual soundcheck on an iPhone, without a laptop](${page("virtual-soundcheck/iphone")}): playing a show's Stems into the mixer from an iPhone, what you need, Preview, and what a phone can't do that a laptop with a DAW can. Tested from an iPhone and a Mac on a real XR18; the iPad has not been confirmed on real hardware.`,
    `- [Privacy](${page("privacy")}): what the app does with your information (it collects none and uses only the local network, for the mixer), how the site counts visits (PostHog, no cookies) and where the beta list is kept (Buttondown).`,
    "",
    "## Optional",
    "",
    `- [ShowRecorder](${showRecorder}): the multitrack recorder for iPhone and iPad, from the same maker, that records the Takes ${SITE_NAME} plays.`,
    "",
    `${SITE_NAME} is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, XR18 and MR18 are trademarks of their owners and are named only to describe compatibility.`,
    "",
  ].join("\n");
}
