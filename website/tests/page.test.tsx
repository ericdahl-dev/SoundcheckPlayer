import { existsSync, readdirSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import RootLayout from "@/app/layout";
import Home from "@/app/page";

const ROOT = path.resolve(__dirname, "..");
const html = renderToStaticMarkup(
  <RootLayout>
    <Home />
  </RootLayout>,
);
// The words a visitor reads: tags, scripts and styles removed.
const text = html
  .replace(/<script[\s\S]*?<\/script>/g, " ")
  .replace(/<style[\s\S]*?<\/style>/g, " ")
  .replace(/<[^>]+>/g, " ")
  .replace(/&#x27;|&apos;/g, "'")
  .replace(/&amp;/g, "&")
  .replace(/\s+/g, " ");
const hrefs = [...html.matchAll(/href="([^"]+)"/g)].map((m) => m[1].replace(/&amp;/g, "&"));
// The page's own words, without the header's and footer's menus (which list every guide by Mixer).
const mainText = (html.match(/<main[\s\S]*?<\/main>/)?.[0] ?? "")
  .replace(/<script[\s\S]*?<\/script>/g, " ")
  .replace(/<[^>]+>/g, " ")
  .replace(/&#x27;|&apos;/g, "'")
  .replace(/&amp;/g, "&")
  .replace(/\s+/g, " ");

describe("the landing page", () => {
  it("says what the app is in the heading", () => {
    expect(html).toMatch(/<h1[^>]*>The virtual soundcheck app<\/h1>/);
    expect(text).toMatch(/plays a show's Stems back into the Mixer over USB, each Stem on its own channel/);
    // The first screen's hard fact: the platforms it runs on, as project.yml targets them.
    expect(text).toMatch(/On iPhone, iPad and Mac, with iOS 26, iPadOS 26 or macOS 26\./);
  });

  // "virtual soundcheck" is what people search for (Eric, 2026-12-03): the heading, the line above it and the opening
  // paragraphs say it, in sentences written for people.
  // The opening is the hero and the statement under it (#what).
  const hero = html.match(/<section class="hero[^"]*"[\s\S]*?<\/section>/)?.[0] ?? "";
  const opening = hero + (html.match(/<section class="section statement" id="what"[\s\S]*?<\/section>/)?.[0] ?? "");
  const openingText = opening.replace(/<[^>]+>/g, " ").replace(/&#x27;|&apos;/g, "'").replace(/\s+/g, " ");

  it("says virtual soundcheck in the heading and the opening, and what one is", () => {
    expect(html.match(/<h1/g)).toHaveLength(1);
    expect(hero).toMatch(/<h1[^>]*>[^<]*virtual soundcheck[^<]*<\/h1>/);
    expect(openingText).toMatch(/SoundcheckPlayer is a virtual soundcheck app/);
    expect(openingText).toMatch(/virtual sound check/);
    expect(openingText).toMatch(/with no band on stage/);
    expect(openingText).toMatch(/church/);
  });

  it("links from the opening to the virtual soundcheck guide", () => {
    expect(opening).toMatch(/<a[^>]*href="\/virtual-soundcheck"[^>]*>[^<]*virtual soundcheck[^<]*<\/a>/);
  });

  // Yamaha's US trademark: a description only. The app's name is SoundcheckPlayer, and the page names no link to Yamaha.
  it("never uses Virtual Soundcheck as a name, and never names Yamaha", () => {
    expect(text).not.toMatch(/Virtual Soundcheck/);
    expect(text).not.toMatch(/Yamaha/);
    expect(text).not.toMatch(/virtual sound ?check(™|®)/i);
  });

  it("says only what's true today: X Air switching, a hand-set list, the formats, preview and the two sources", () => {
    expect(text).toMatch(/X Air \(XR18 and MR18\)/);
    expect(text).toContain("Run on a real XR18, from an iPhone and from a Mac, and on a real MR18.");
    expect(text).not.toMatch(/MR18 has not been run/);
    expect(text).toMatch(/switches .*to USB/i);
    expect(text).toMatch(/Restore/);
    expect(text).toMatch(/hand-set list/i);
    expect(text).toMatch(/WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3/);
    expect(text).toMatch(/any common (sample )?rate/i);
    expect(text).toMatch(/phone speaker/i);
    expect(text).toMatch(/Stems from ShowRecorder, with Markers/);
    // v0.12.0: the routing chip, the mini player, two copies filling Gaps; the X32 and M32 only as the beta's.
    expect(text).toMatch(/1-12 on USB/);
    expect(text).toMatch(/mini player/i);
    expect(text).toMatch(/Gaps/);
    for (const sentence of mainText.split(/(?<=[.?])\s+/).filter((s) => /X32|M32/.test(s) && !/trademarks/.test(s))) {
      // Only an iPhone or iPad beta switches one: a Mac can't tell it is a TestFlight build (TestFlightBuild.isThisBuild).
      expect(sentence).toMatch(/iPhone and iPad beta|in testing/);
    }
    expect(text).toMatch(/Folder of Stems/);
    expect(text).toMatch(/DAW/);
  });

  it("has no pricing and no App Store link", () => {
    expect(text).not.toMatch(/\$\d|price|pricing|subscription|free trial/i);
    expect(hrefs.some((h) => h.includes("apps.apple.com"))).toBe(false);
    expect(text).not.toMatch(/App Store/);
  });

  it("offers Get the beta, which goes to the public TestFlight link, and keeps the email sign-up", () => {
    const buttons = html.match(/<a[^>]*href="https:\/\/testflight\.apple\.com\/join\/4UMkNjRH"[^>]*>Get the beta<svg/g) ?? [];
    expect(buttons.length).toBeGreaterThanOrEqual(3);
    for (const b of buttons) expect(b).toMatch(/data-track="join_beta_clicked"/);
    expect(html).toMatch(/<section[^>]*id="beta"[\s\S]*?<form/);
  });

  it("signs people up through Buttondown, tagged soundcheckplayer, as a plain form post", () => {
    const form = html.match(/<form[\s\S]*?<\/form>/)?.[0] ?? "";
    expect(form).toMatch(/action="https:\/\/buttondown\.com\/api\/emails\/embed-subscribe\/ericdahl\.dev"/);
    expect(form).toMatch(/method="post"/);
    const email = form.match(/<input[^>]*type="email"[^>]*>/)?.[0] ?? "";
    expect(email).toMatch(/name="email"/);
    expect(email).toMatch(/required/);
    expect(form).toMatch(/type="hidden" name="metadata__interest" value="soundcheckplayer"/);
    expect(form).toMatch(/<label[^>]*for="beta-email"/);
  });

  it("tags every link to showrecorder.app", () => {
    const sr = hrefs.filter((h) => h.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(0);
    for (const h of sr) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=(landing|home-section)$/);
  });

  it("has a ShowRecorder section with its own tagged button and a screenshot", () => {
    const section = html.match(/<section[^>]*id="record"[\s\S]*?<\/section>/)?.[0] ?? "";
    expect(section).toMatch(/<h2[^>]*>First, record the show</);
    expect(section).toMatch(/href="https:\/\/showrecorder\.app\/\?utm_source=soundcheckplayer&(amp;)?utm_campaign=home-section"/);
    expect(section).toMatch(/<img[^>]*alt="ShowRecorder on iPhone/);
  });

  it("has privacy and support in the footer", () => {
    const footer = html.match(/<footer[\s\S]*?<\/footer>/)?.[0] ?? "";
    expect(footer).toMatch(/href="\/privacy"[^>]*>Privacy</);
    expect(footer).toMatch(/href="\/support"[^>]*>Support</);
    expect(footer).toMatch(/ShowRecorder/);
  });

  it("discloses the visit counts and the email list on the page", () => {
    expect(html).toMatch(/id="privacy"/);
    const privacy = html.slice(html.indexOf('id="privacy"'));
    expect(privacy.slice(0, privacy.indexOf("</section>"))).toMatch(/href="\/privacy"/);
    expect(text).toMatch(/PostHog/);
    expect(text).toMatch(/no cookies/i);
    expect(text).toMatch(/Buttondown/);
  });

  it("uses plain sentences: no exclamation points or em dashes", () => {
    expect(text).not.toMatch(/!/);
    expect(text).not.toMatch(/—/);
  });

  it("never shows the Cambridge-MT test Stems", () => {
    expect(text).not.toMatch(/Scarlett|Maracas|Cabasa|Elec Piano|Percussion/);
  });

  it("only uses images that exist and were checked to be safe to ship", () => {
    const srcs = [...html.matchAll(/(?:src|srcSet|srcset)="([^"]+)"/g)].map((m) => m[1]);
    expect(srcs.length).toBeGreaterThan(0);
    for (const s of srcs) {
      expect(s).toMatch(
        /^\/images\/(ipad|iphone|folder-picker|showrecorder)-[a-z0-9-]+-dark\.jpg$|^\/images\/app-icon-256\.png$/,
      );
      expect(existsSync(path.join(ROOT, "public", s))).toBe(true);
    }
  });

  it("gives every image alt text", () => {
    for (const img of html.match(/<img[^>]*>/g) ?? []) expect(img).toMatch(/alt="[^"]*"/);
  });

  // The hero's collage (the triptych deal): its first set is an iPad whose meters lead, and an iPhone beside it. The
  // pictures are the app's own App Store frames of the fixture Show (docs/app-store/screenshots); the collage is one
  // image to a screen reader, with a label that names each screen.
  describe("the hero's collage", () => {
    const collage = hero.match(/<div class="ly-collage[\s\S]*?<div class="span-3 start-10/)?.[0] ?? "";
    const firstSet = collage.match(/<div class="ly-collage__set is-on">[\s\S]*?(?=<div class="ly-collage__set")/)?.[0] ?? "";
    const srcs = (part: string) => [...part.matchAll(/<img[^>]*src="([^"]+)"/g)].map((m) => m[1]);

    it("shows an iPad, then an iPhone, first", () => {
      const [ipad, phone] = srcs(firstSet);
      expect(ipad).toMatch(/^\/images\/ipad-/);
      expect(phone).toMatch(/^\/images\/iphone-/);
    });

    it("is one image with a label naming the iPad and the iPhone, and its pieces are decoration", () => {
      expect(collage).toMatch(/role="img"/);
      expect(collage).toMatch(/aria-label="[^"]*iPad[^"]*iPhone[^"]*"/);
      for (const img of collage.match(/<img[^>]*>/g) ?? []) expect(img).toMatch(/alt=""/);
      expect(collage.match(/<div class="ly-collage__set"[^>]*aria-hidden="true"/g)?.length).toBe(2);
    });

    it("uses image files that exist", () => {
      expect(srcs(collage).length).toBeGreaterThanOrEqual(7);
      for (const src of srcs(collage)) expect(existsSync(path.join(ROOT, "public", src))).toBe(true);
    });
  });

  // No image on the site may come from the Cambridge-MT test Stems, nor carry their names.
  it("has no image file named after the test Stems", () => {
    for (const name of readdirSync(path.join(ROOT, "public", "images"))) {
      expect(name).not.toMatch(/scarlett|cambridge|mt-|band|drums|percussion|maracas|cabasa|elec|piano|stems-test/i);
    }
  });
});
