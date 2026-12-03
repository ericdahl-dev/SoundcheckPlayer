// The beta sign-up, until there is a public TestFlight link (TESTFLIGHT_URL in lib/site.ts).
// The same approach as showrecorder.app's release news form: a plain form post to Buttondown's embed endpoint, so it
// works with JavaScript off, on Eric's existing newsletter "ericdahl.dev". The free plan has no tags, so each signup
// carries metadata interest=soundcheckplayer to keep this list apart.
export const BUTTONDOWN_ACTION = "https://buttondown.com/api/emails/embed-subscribe/ericdahl.dev";
export const SIGNUP_INTEREST = "soundcheckplayer";
