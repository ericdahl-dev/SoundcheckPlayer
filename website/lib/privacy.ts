// The privacy words the home page and /privacy share, so the two cannot drift apart. The home page's privacy section
// shows SITE_VISITS and SITE_BETA_LIST and links to /privacy, which repeats them and adds the detail and the app.
//
// Each sentence was checked against lib/analytics.ts (PostHog: cookieless, memory only, no autocapture or
// recordings), the Owned Sites project settings (it discards IP addresses) and lib/signup.ts (the Buttondown form).
// Change the setup and these words together.

// The day the privacy page last changed what it says. ISO for <time>, and the same day in words.
export const PRIVACY_EFFECTIVE = "2026-12-03";
export const PRIVACY_EFFECTIVE_WORDS = "December 3, 2026";

// The app version the app part of /privacy was checked against, in the app's code.
export const PRIVACY_APP_VERSION = "0.11.0";

export const SITE_VISITS =
  "This site counts visits with PostHog, with no cookies and nothing stored in your browser. PostHog works out a visitor from an anonymous hash that changes every day and does not keep your IP address. It also counts clicks on Get the beta and sign-ups.";

export const SITE_BETA_LIST =
  "The beta list is kept on Buttondown. It holds your email address and that you asked about SoundcheckPlayer. Every email has a one-click unsubscribe.";
