// Site-wide constants. The page reads these instead of hard-coding URLs.

export const SITE_NAME = "SoundcheckPlayer";
export const SITE_URL = "https://soundcheckplayer.app";
export const SITE_DESCRIPTION =
  "Play your multitrack Stems from an iPhone, iPad or Mac back into the mixer over USB, for a virtual soundcheck without the band.";

// SoundcheckPlayer's support mailbox: the email fallback when the chat does not load, and the contact on /support.
export const CONTACT_EMAIL = "soundcheckplayer@ericdahl.dev";

// The public TestFlight link. While it is null, "Get the beta" goes to the email sign-up on the page.
// Fill it in once SoundcheckPlayer goes to External testers (issue #80).
export const TESTFLIGHT_URL = null as string | null;

// Where "Get the beta" goes: TestFlight once there is a public link, the email sign-up until then.
export function betaCta(testflightUrl: string | null = TESTFLIGHT_URL): { href: string; testflight: boolean } {
  return testflightUrl ? { href: testflightUrl, testflight: true } : { href: "#beta", testflight: false };
}

// Every link to showrecorder.app is tagged, so PostHog (Owned Sites) shows the visits this site sent.
const SHOWRECORDER_URL = "https://showrecorder.app";

// `campaign` says where the link is: "landing" for the home page, "privacy", "support" and "virtual-soundcheck" for
// those pages, "llms" for /llms.txt.
export type Campaign = "landing" | "privacy" | "support" | "virtual-soundcheck" | "llms";

export function showRecorderLink(path = "/", campaign: Campaign = "landing"): string {
  return `${SHOWRECORDER_URL}${path}?utm_source=soundcheckplayer&utm_campaign=${campaign}`;
}

// Where people ask for help, and the contact on /privacy and /support. Every contact link reads this one constant.
// TODO(Eric): the SoundcheckPlayer support address is pending the owner's choice. Until then this is ShowRecorder's
// support page, from the same developer. When there is an address, set it here (a mailto: works) and reword the
// contact lines in app/support/page.tsx and app/privacy/page.tsx, which say where the link goes.
export const SUPPORT_CONTACT_URL = showRecorderLink("/support", "support");
