// Site-wide constants. The page reads these instead of hard-coding URLs.

export const SITE_NAME = "SoundcheckPlayer";
export const SITE_URL = "https://soundcheckplayer.app";
export const SITE_DESCRIPTION =
  "Virtual soundcheck app for iPhone, iPad and Mac. Play your multitrack Stems back into an XR18 or another mixer over USB, and mix without the band.";

// The public TestFlight link. While it is null, "Get the beta" goes to the email sign-up on the page.
// Fill it in once SoundcheckPlayer goes to External testers (issue #80).
export const TESTFLIGHT_URL = null as string | null;

// Where "Get the beta" goes: TestFlight once there is a public link, the email sign-up until then.
export function betaCta(testflightUrl: string | null = TESTFLIGHT_URL): { href: string; testflight: boolean } {
  return testflightUrl ? { href: testflightUrl, testflight: true } : { href: "#beta", testflight: false };
}

// Every link to showrecorder.app is tagged, so PostHog (Owned Sites) shows the visits this site sent.
const SHOWRECORDER_URL = "https://showrecorder.app";

// `campaign` says where the link is: "landing" for the page, "llms" for /llms.txt.
export function showRecorderLink(path = "/", campaign: "landing" | "llms" = "landing"): string {
  return `${SHOWRECORDER_URL}${path}?utm_source=soundcheckplayer&utm_campaign=${campaign}`;
}
