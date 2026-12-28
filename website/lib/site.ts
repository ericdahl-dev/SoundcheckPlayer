// Site-wide constants. The page reads these instead of hard-coding URLs.

export const SITE_NAME = "SoundcheckPlayer";
export const SITE_URL = "https://soundcheckplayer.app";
export const SITE_DESCRIPTION =
  "Virtual soundcheck app for iPhone, iPad and Mac. Play your multitrack Stems back into an XR18 or another mixer over USB, and mix without the band.";

// SoundcheckPlayer's support mailbox: the email fallback when the chat does not load, and the contact on /support.
export const CONTACT_EMAIL = "soundcheckplayer@ericdahl.dev";

// The public TestFlight link for the External group (v0.11.0 passed Beta App Review on 2026-12-03; capped at 100
// testers). Set it back to null to send "Get the beta" to the email sign-up on the page instead.
export const TESTFLIGHT_URL = "https://testflight.apple.com/join/4UMkNjRH" as string | null;

// Where "Get the beta" goes: TestFlight once there is a public link, the email sign-up until then.
export function betaCta(testflightUrl: string | null = TESTFLIGHT_URL): { href: string; testflight: boolean } {
  return testflightUrl ? { href: testflightUrl, testflight: true } : { href: "#beta", testflight: false };
}

// The audio files SoundcheckPlayer plays (Packages/SoundcheckKit/Sources/StemFolder/StemFolderScan.swift,
// `audioExtensions`). The home page, /support, the guide and /llms.txt all read this one list, so they can't drift.
export const AUDIO_FORMATS = "WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3";

// Every link to showrecorder.app is tagged, so PostHog (Owned Sites) shows the visits this site sent.
const SHOWRECORDER_URL = "https://showrecorder.app";

// `campaign` says where the link is: "landing" for the home page, "privacy", "support" and "virtual-soundcheck" for
// those pages, "home-section" for the ShowRecorder section on the home page, "virtual-soundcheck-<mixer>" for the guides by Mixer, "virtual-soundcheck-export-stems" for the DAW export guide, "llms" for /llms.txt, "llms-full" for /llms-full.txt.
export type Campaign = "landing" | "home-section" | "privacy" | "support" | "virtual-soundcheck" | "virtual-soundcheck-xr18" | "virtual-soundcheck-x32" | "virtual-soundcheck-wing" | "virtual-soundcheck-iphone" | "virtual-soundcheck-export-stems" | "llms" | "llms-full";

export function showRecorderLink(path = "/", campaign: Campaign = "landing"): string {
  return `${SHOWRECORDER_URL}${path}?utm_source=soundcheckplayer&utm_campaign=${campaign}`;
}

// Where people ask for help, and the contact on /privacy and /support. Every contact link reads this one constant.
export const SUPPORT_CONTACT_URL = `mailto:${CONTACT_EMAIL}`;

// The crawlers that feed AI search and assistants, named in robots.txt so the policy is explicit: all of them may
// read the site. The same list as showrecorder.app; training crawlers (Google-Extended, Applebot-Extended, CCBot)
// are included on purpose.
export const AI_CRAWLERS = [
  "GPTBot",
  "OAI-SearchBot",
  "ChatGPT-User",
  "ClaudeBot",
  "Claude-SearchBot",
  "Claude-User",
  "PerplexityBot",
  "Perplexity-User",
  "Google-Extended",
  "Applebot",
  "Applebot-Extended",
  "CCBot",
];
