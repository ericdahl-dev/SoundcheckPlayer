import { FAQ } from "@/lib/faq";
import { type Guide, type QuestionEntry, type Step, parts } from "@/lib/guide";
import { EXPORT_STEMS_GUIDE } from "@/lib/guides/exportStems";
import { IPHONE_GUIDE } from "@/lib/guides/iphone";
import { WING_GUIDE } from "@/lib/guides/wing";
import { X32_GUIDE } from "@/lib/guides/x32";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { SUMMARY, questions } from "@/lib/questions";
import { AUDIO_FORMATS, SITE_NAME, SITE_URL, TESTFLIGHT_URL, showRecorderLink } from "@/lib/site";
import {
  COMPARISON,
  FORMATS,
  GUIDES_BY_MIXER,
  HOWTO_TITLE,
  PAGE_PATH,
  PAGE_TITLE,
  STEPS,
  virtualSoundcheckFaq,
  RECORD_SECTION,
  LIMITS_SECTION,
} from "@/lib/virtualSoundcheck";

// The text of /llms.txt (a short map) and /llms-full.txt (the facts, the questions and every guide on one page): what an AI assistant may say
// about SoundcheckPlayer.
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

// The facts both files open with. `campaign` tags the showrecorder.app link with the file it is in.
function facts(testflightUrl: string | null, campaign: "llms" | "llms-full"): string[] {
  const showRecorder = showRecorderLink("/", campaign);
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
    "- Run on real hardware so far: an XR18, from an iPhone and from a Mac, and an MR18. The iPad has not been run on real hardware.",
    "- Price: none has been announced.",
    "- Plays a ShowRecorder Take: pick a Take from a Show recorded with ShowRecorder. Its Markers come along, so you can jump to the song you want to work on.",
    `- Plays a Folder of Stems from a DAW: a multitrack export in ${AUDIO_FORMATS}, at any common sample rate. You set which channel each Stem plays on.`,
    `- X Air mixers (XR18 and MR18): ${SITE_NAME} switches the channels it plays on to USB before it plays, and Restore puts them back the way they were when you are done.`,
    "- Other mixers: the app shows a hand-set list of the channels to set to USB on the mixer. You switch them yourself, then play.",
    "- Preview: mixes every Stem to stereo on the phone speaker, with no mixer, so you can learn the songs and find your Markers before the gig.",
    "",
  ];
}

const TRADEMARKS = `${SITE_NAME} is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, XR18, MR18, X32, M32 and WING are trademarks of their owners and are named only to describe compatibility.`;

export function llmsTxt(testflightUrl: string | null = TESTFLIGHT_URL): string {
  return [
    ...facts(testflightUrl, "llms"),
    "## Questions",
    "",
    ...questions(testflightUrl).flatMap((f) => [`### ${f.q}`, "", f.a, ""]),
    "## Pages",
    "",
    `- [${SITE_NAME}](${page()}): the home page. What the app plays, what it does on the mixer, and Preview.`,
    `- [Get the beta](${page("#beta")}): the email sign-up for the TestFlight invite.`,
    `- [Support](${page("support")}): common questions (choosing a folder, not a file; the audio files it plays; switching to USB and Restore; the hand-set list; Preview) and how to reach the developer.`,
    `- [How to do a virtual soundcheck](${page("virtual-soundcheck")}): a step-by-step guide for any mixer (the hand-set list of USB returns, or the switch on an XR18 or MR18), where the multitrack comes from, what to record and from which tap point, what a virtual soundcheck can't do, a laptop with a DAW compared with a phone, and common questions.`,
    `- [XR18 and MR18 virtual soundcheck from iPhone or Mac](${page("virtual-soundcheck/xr18")}): the steps on a Behringer XR18 or Midas MR18, which the app switches to USB and back. Tested on a real XR18 and on a real MR18.`,
    `- [X32 and M32 virtual soundcheck from iPhone or Mac](${page("virtual-soundcheck/x32")}): the steps on a Behringer X32 or Midas M32 with a USB card. The app shows a hand-set list of the channels to put on the card; switching them for you is in the iPhone and iPad beta and has not been run on a real desk.`,
    `- [WING virtual soundcheck from an iPhone or Mac](${page("virtual-soundcheck/wing")}): the steps on a Behringer WING with the hand-set list: the app shows the channels to play on, and you patch their ALT inputs to USB Audio on the WING. SoundcheckPlayer does not switch a WING and has not been run on one.`,
    `- [A virtual soundcheck on an iPhone, without a laptop](${page("virtual-soundcheck/iphone")}): playing a show's Stems into the mixer from an iPhone, what you need, Preview, and what a phone can't do that a laptop with a DAW can. Tested from an iPhone and a Mac on a real XR18; the iPad has not been confirmed on real hardware.`,
    `- [Export Stems from a DAW for a virtual soundcheck](${page("virtual-soundcheck/export-stems-from-daw")}): how to export a multitrack from Reaper, Logic Pro or Pro Tools as one numbered file for each channel, and what SoundcheckPlayer reads: the formats, the numbers, stereo files and folders. Nobody has recorded running these exports through the app.`,
    `- [Privacy](${page("privacy")}): what the app does with your information (it collects none and uses only the local network, for the mixer), how the site counts visits (PostHog, no cookies) and where the beta list is kept (Buttondown).`,
    "",
    "## Optional",
    "",
    `- [The guides on one page](${page("llms-full.txt")}): the facts, the home page's and Support's questions, and every guide in full, with its steps, questions and sources.`,
    `- [ShowRecorder](${showRecorder}): the multitrack recorder for iPhone and iPad, from the same maker, that records the Takes ${SITE_NAME} plays.`,
    "",
    TRADEMARKS,
    "",
  ].join("\n");
}

// Plain ASCII: nginx serves .txt files with no character set. The guides' only other character is the picker's "›".
export function ascii(text: string): string {
  return text.replace(/\u203a/g, ">");
}

// A link for llms-full.txt: this site's paths made absolute, and a showrecorder.app link tagged llms-full.
function fullHref(href: string): string {
  if (href.startsWith("/")) return `${SITE_URL}${href}`;
  const sr = href.match(/^https:\/\/showrecorder\.app(\/[^?]*)/);
  return sr ? showRecorderLink(sr[1], "llms-full") : href;
}

// A guide's text for llms-full.txt: ASCII, each [words](href) kept as "words (absolute address)".
export function fullText(text: string): string {
  return ascii(parts(text).map((part) => (part.href ? `${part.text} (${fullHref(part.href)})` : part.text)).join(""));
}

function fullSteps(steps: Step[]): string[] {
  return [...steps.map((step, i) => `${i + 1}. ${step.name} ${fullText(step.text)}`), ""];
}

function fullQuestions(entries: QuestionEntry[]): string[] {
  return entries.flatMap((entry) => [`#### ${entry.question}`, "", fullText(entry.answer), ""]);
}

function fullGuide(guide: Guide): string[] {
  return [
    `## ${guide.title}`,
    "",
    `${SITE_URL}${guide.path}`,
    "",
    fullText(guide.lead),
    "",
    ...guide.intro.flatMap((p) => [fullText(p), ""]),
    ...[...guide.before, ...guide.after].flatMap((s) => [
      `### ${s.heading}`,
      "",
      ...s.paragraphs.flatMap((p) => [fullText(p), ""]),
      ...(s.bullets ? [...s.bullets.map((b) => `- ${fullText(b)}`), ""] : []),
    ]),
    `### ${guide.howTo.title}`,
    "",
    ...fullSteps(guide.howTo.steps),
    "### Questions",
    "",
    ...fullQuestions(guide.faq),
    "### Sources",
    "",
    ...guide.sources.map((s) => `- ${s.text}: ${fullHref(s.href)} (${s.covers})`),
    "",
    ...guide.smallPrint.map((p) => fullText(p)),
    "",
  ];
}

// /llms-full.txt: the facts, the home page's and /support's questions, then the main guide and every guide by Mixer
// in full, as the pages show them.
export function llmsFullTxt(testflightUrl: string | null = TESTFLIGHT_URL): string {
  return [
    ...facts(testflightUrl, "llms-full"),
    "## Questions",
    "",
    ...questions(testflightUrl).flatMap((f) => [`### ${f.q}`, "", f.a, ""]),
    "## Support: common questions",
    "",
    `${page("support")}`,
    "",
    ...FAQ.flatMap((entry) => [`### ${entry.question}`, "", ...entry.answer.flatMap((p) => [ascii(p), ""])]),
    `## ${PAGE_TITLE}`,
    "",
    `${SITE_URL}${PAGE_PATH}`,
    "",
    `### ${HOWTO_TITLE}`,
    "",
    ...fullSteps(STEPS),
    "### Guides by mixer",
    "",
    ...GUIDES_BY_MIXER.map((g) => `- ${g.text} (${fullHref(g.href)}): ${g.note}`),
    "",
    "### Where the multitrack comes from",
    "",
    `Record it with ShowRecorder (${showRecorderLink("/", "llms-full")}), which records every channel the mixer sends over USB, each to its own file, on an iPhone or iPad. Or export one file per channel from a DAW. ${SITE_NAME} plays ${FORMATS}. Files are converted to the interface's rate as they play. Start a file's name with its channel number, like "01 Kick", and it plays on that channel. How to export from Reaper, Logic Pro or Pro Tools: ${SITE_URL}/virtual-soundcheck/export-stems-from-daw`,
    "",
    ...[RECORD_SECTION, LIMITS_SECTION].flatMap((section) => [
      `### ${section.heading}`,
      "",
      ...section.paragraphs.flatMap((p) => [fullText(p), ""]),
    ]),
    `### A laptop with a DAW, or a phone with ${SITE_NAME}`,
    "",
    ...COMPARISON.map((row) => `- ${row.topic}: laptop with a DAW: ${row.laptop} Phone with ${SITE_NAME}: ${row.phone}`),
    "",
    "### Questions",
    "",
    ...fullQuestions(virtualSoundcheckFaq(testflightUrl)),
    `"virtual soundcheck" is used here only to describe playing a recording back through a mixer. ${SITE_NAME} is not affiliated with Yamaha.`,
    "",
    ...[XR18_GUIDE, X32_GUIDE, WING_GUIDE, IPHONE_GUIDE, EXPORT_STEMS_GUIDE].flatMap(fullGuide),
    `${SITE_NAME} is not affiliated with or endorsed by Behringer, Midas, Klark Teknik or Music Tribe. X Air, XR18, MR18, X32, M32 and WING are trademarks of their owners and are named only to describe compatibility.`,
    "",
  ].join("\n");
}
