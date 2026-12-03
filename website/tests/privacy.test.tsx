import PrivacyPage, { metadata } from "@/app/privacy/page";
import Home from "@/app/page";
import { POSTHOG_OPTIONS } from "@/lib/analytics";
import { PRIVACY_EFFECTIVE, SITE_BETA_LIST, SITE_VISITS } from "@/lib/privacy";
import { BUTTONDOWN_ACTION } from "@/lib/signup";
import { SUPPORT_CONTACT_URL } from "@/lib/site";
import { expectNoInventedClaims, renderPage } from "./render";

// /privacy is the app's privacy policy address for the App Store, so each sentence is one that was checked: the app
// part against the app's code (2026-12-03, v0.11.0), the site part against lib/analytics.ts and lib/signup.ts.

const page = renderPage(<PrivacyPage />);
const home = renderPage(<Home />);

describe("the privacy page", () => {
  it("renders with one heading, the effective date and two separate parts", () => {
    expect(page.html.match(/<h1/g)).toHaveLength(1);
    expect(page.main).toMatch(/<h1[^>]*>[^<]*Privacy[^<]*<\/h1>/);
    expect(PRIVACY_EFFECTIVE).toBe("2026-12-03");
    expect(page.main).toMatch(/<time[^>]*dateTime="2026-12-03"[^>]*>December 3, 2026<\/time>/i);
    expect(page.main).toMatch(/<h2[^>]*id="app"[^>]*>The app<\/h2>/);
    expect(page.main).toMatch(/<h2[^>]*id="website"[^>]*>This website<\/h2>/);
    expect(page.main.indexOf('id="app"')).toBeLessThan(page.main.indexOf('id="website"'));
  });

  it("has its own title, description and canonical address", () => {
    expect(metadata.title).toBe("Privacy - SoundcheckPlayer");
    expect(String(metadata.description)).toMatch(/app/);
    expect(String(metadata.description)).toMatch(/PostHog|website|site/);
    expect(String(metadata.description).length).toBeLessThanOrEqual(155);
    expect(metadata.alternates?.canonical).toBe("/privacy");
    expect(metadata.openGraph).toMatchObject({ url: "/privacy", title: "Privacy - SoundcheckPlayer" });
  });

  it("says what the app does and does not do, as checked in its code", () => {
    const app = page.text.slice(page.text.indexOf("The app"), page.text.indexOf("This website"));
    expect(app).toMatch(/does not collect/i);
    expect(app).toMatch(/no analytics/i);
    expect(app).toMatch(/no crash reporting/i);
    expect(app).toMatch(/no requests to the internet/i);
    expect(app).toMatch(/local network/i);
    expect(app).toMatch(/OSC/);
    expect(app).toMatch(/port 10024/);
    expect(app).toMatch(/Find mixers/);
    expect(app).toMatch(/SoundcheckPlayer\.json/);
    expect(app).toMatch(/on the device/i);
    expect(app).toMatch(/does not record/i);
    expect(app).toMatch(/version 0\.11\.0/);
    // The site's tools are not in the app, and the app part must not suggest they are.
    expect(app).not.toMatch(/PostHog|Buttondown|cookie/i);
  });

  it("describes the site's visit counts the way lib/analytics.ts sets them up", () => {
    expect(POSTHOG_OPTIONS).toMatchObject({ cookieless_mode: "always", persistence: "memory", autocapture: false, disable_session_recording: true });
    const site = page.text.slice(page.text.indexOf("This website"));
    expect(site).toMatch(/PostHog/);
    expect(site).toMatch(/no cookies/i);
    expect(site).toMatch(/no session recordings/i);
    expect(site).toMatch(/Get the beta/);
  });

  it("describes the beta list the way the form is set up", () => {
    expect(BUTTONDOWN_ACTION).toMatch(/^https:\/\/buttondown\.com\//);
    const site = page.text.slice(page.text.indexOf("This website"));
    expect(site).toMatch(/Buttondown/);
    expect(site).toMatch(/email address/);
    expect(site).toMatch(/unsubscribe/);
    expect(site).toMatch(/confirm/);
  });

  it("uses the same words as the home page's privacy section, which links here", () => {
    for (const words of [SITE_VISITS, SITE_BETA_LIST]) {
      expect(page.text).toContain(words);
      expect(home.text).toContain(words);
    }
    const section = home.html.match(/<section id="privacy"[\s\S]*?<\/section>/)?.[0] ?? "";
    expect(section).toMatch(/<a[^>]*href="\/privacy"/);
  });

  it("gives the contact from the one support constant", () => {
    expect(page.main).toContain(`href="${SUPPORT_CONTACT_URL.replace(/&/g, "&amp;")}"`);
  });

  it("claims nothing that was not checked: no price, no law it complies with, no ratings", () => {
    expectNoInventedClaims(page.text);
    expect(page.text).not.toMatch(/App Store rating|military|bank-grade|encrypt/i);
    expect(page.text).not.toMatch(/never sell|we do not sell|third parties/i);
  });

  it("tags every link to showrecorder.app and never glues one to a word", () => {
    const sr = page.hrefs.filter((h) => h.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(0);
    // The contact is the one support constant, tagged "support"; every other link is tagged with this page.
    for (const h of sr.filter((h) => h !== SUPPORT_CONTACT_URL)) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=privacy$/);
    expect(SUPPORT_CONTACT_URL).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=support$/);
    expect(page.text).not.toMatch(/https?:\/\//);
  });

  it("has the header, and privacy and support in the footer", () => {
    expect(page.html).toMatch(/<a[^>]*href="\/"[^>]*class="brand"/);
    expect(page.html).toMatch(/<a[^>]*href="\/#beta"[^>]*>Get the beta<\/a>/);
    expect(page.footer).toMatch(/href="\/privacy"[^>]*>Privacy</);
    expect(page.footer).toMatch(/href="\/support"[^>]*>Support</);
  });
});
