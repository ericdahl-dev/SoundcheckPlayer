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

describe("the landing page", () => {
  it("says what the app is in the heading", () => {
    expect(html).toMatch(/<h1[^>]*>[^<]*Stems[^<]*<\/h1>/);
    expect(text).toMatch(/iPhone, iPad and Mac/);
    expect(text).toMatch(/back into the Mixer over USB/i);
  });

  // "virtual soundcheck" is what people search for (Eric, 2026-12-03): the heading, the line above it and the opening
  // paragraphs say it, in sentences written for people.
  it("says virtual soundcheck in the heading and the opening, and what one is", () => {
    const hero = html.match(/<section class="hero">[\s\S]*?<\/section>/)?.[0] ?? "";
    const heroText = hero.replace(/<[^>]+>/g, " ").replace(/&#x27;|&apos;/g, "'").replace(/\s+/g, " ");
    expect(hero.match(/<h1/g)).toHaveLength(1);
    expect(hero).toMatch(/<h1[^>]*>[^<]*virtual soundcheck[^<]*<\/h1>/);
    expect(heroText).toMatch(/Virtual soundcheck app for iPhone, iPad and Mac/);
    expect(heroText).toMatch(/SoundcheckPlayer is a virtual soundcheck app/);
    expect(heroText).toMatch(/virtual sound check/);
    expect(heroText).toMatch(/with no band on stage/);
    expect(heroText).toMatch(/X Air \(XR18 and MR18\)/);
    expect(heroText).toMatch(/church/);
  });

  it("links from the opening to the virtual soundcheck guide", () => {
    const hero = html.match(/<section class="hero">[\s\S]*?<\/section>/)?.[0] ?? "";
    expect(hero).toMatch(/<a href="\/virtual-soundcheck">[^<]*virtual soundcheck[^<]*<\/a>/);
  });

  // Yamaha's US trademark: a description only. The app's name is SoundcheckPlayer, and the page names no link to Yamaha.
  it("never uses Virtual Soundcheck as a name, and never names Yamaha", () => {
    expect(text).not.toMatch(/Virtual Soundcheck/);
    expect(text).not.toMatch(/Yamaha/);
    expect(text).not.toMatch(/virtual sound ?check(™|®)/i);
  });

  it("says only what's true today: X Air switching, a hand-set list, the formats, preview and the two sources", () => {
    expect(text).toMatch(/X Air \(XR18 and MR18\)/);
    expect(text).toMatch(/switches .*to USB/i);
    expect(text).toMatch(/Restore/);
    expect(text).toMatch(/hand-set list/i);
    expect(text).toMatch(/WAV, AIFF, Apple Lossless, AAC, FLAC and MP3/);
    expect(text).toMatch(/any common (sample )?rate/i);
    expect(text).toMatch(/phone speaker/i);
    expect(text).toMatch(/ShowRecorder Takes? with Markers/);
    expect(text).toMatch(/Folder of Stems/);
    expect(text).toMatch(/DAW/);
  });

  it("has no pricing and no App Store link", () => {
    expect(text).not.toMatch(/\$\d|price|pricing|subscription|free trial/i);
    expect(hrefs.some((h) => h.includes("apps.apple.com"))).toBe(false);
    expect(text).not.toMatch(/App Store/);
  });

  it("offers Get the beta, which goes to the public TestFlight link, and keeps the email sign-up", () => {
    expect(html).toMatch(/<a[^>]*href="https:\/\/testflight\.apple\.com\/join\/4UMkNjRH"[^>]*>Get the beta<\/a>/);
    expect(html).toMatch(/id="beta"/);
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
    for (const h of sr) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=landing$/);
  });

  it("has privacy and support in the footer", () => {
    const footer = html.match(/<footer[\s\S]*?<\/footer>/)?.[0] ?? "";
    expect(footer).toMatch(/href="\/privacy"[^>]*>Privacy</);
    expect(footer).toMatch(/href="\/support"[^>]*>Support</);
    expect(footer).toMatch(/ShowRecorder/);
  });

  it("discloses the visit counts and the email list on the page", () => {
    expect(html).toMatch(/id="privacy"/);
    expect(html.match(/<section id="privacy"[\s\S]*?<\/section>/)?.[0]).toMatch(/href="\/privacy"/);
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
        /^\/images\/(takes|preview)-(dark|light)\.jpg$|^\/images\/(ipad|iphone)-[a-z0-9-]+-dark\.jpg$|^\/images\/app-icon-256\.png$/,
      );
      expect(existsSync(path.join(ROOT, "public", s))).toBe(true);
    }
  });

  it("gives every image alt text", () => {
    for (const img of html.match(/<img[^>]*>/g) ?? []) expect(img).toMatch(/alt="[^"]*"/);
  });

  // showrecorder.app's hero: an iPad whose meters lead, and an iPhone standing at its foot, beside it rather than
  // over it. Both are the app's own App Store frames of the fixture Show (docs/app-store/screenshots).
  describe("the hero's device pair", () => {
    const hero = html.match(/<section class="hero">[\s\S]*?<\/section>/)?.[0] ?? "";
    const devices = hero.match(/<div class="devices">[\s\S]*?<\/div>/)?.[0] ?? "";
    const imgIn = (kind: string) =>
      devices.match(new RegExp(`<picture class="device device--${kind}">[\\s\\S]*?(<img[^>]*>)`))?.[1] ?? "";

    it("shows an iPad, then an iPhone, in the hero", () => {
      expect(devices).not.toBe("");
      expect(devices.indexOf("device--ipad")).toBeGreaterThan(-1);
      expect(devices.indexOf("device--phone")).toBeGreaterThan(devices.indexOf("device--ipad"));
    });

    it("gives each device alt text that names it, and its width and height", () => {
      const ipad = imgIn("ipad");
      const phone = imgIn("phone");
      expect(ipad).toMatch(/alt="[^"]*iPad[^"]*"/);
      expect(phone).toMatch(/alt="[^"]*iPhone[^"]*"/);
      for (const img of [ipad, phone]) {
        expect(img).toMatch(/width="\d+"/);
        expect(img).toMatch(/height="\d+"/);
        expect(img).toMatch(/loading="eager"/);
      }
    });

    it("sizes each image to its frame's shape: 3:4 for the 13-inch iPad, 1320:2868 for the iPhone", () => {
      const size = (img: string) => [Number(img.match(/width="(\d+)"/)?.[1]), Number(img.match(/height="(\d+)"/)?.[1])];
      const [iw, ih] = size(imgIn("ipad"));
      const [pw, ph] = size(imgIn("phone"));
      expect(ih / iw).toBeCloseTo(2752 / 2064, 2);
      expect(ph / pw).toBeCloseTo(2868 / 1320, 2);
    });

    it("uses image files that exist", () => {
      for (const img of [imgIn("ipad"), imgIn("phone")]) {
        const src = img.match(/src="([^"]+)"/)?.[1] ?? "";
        expect(src).toMatch(/^\/images\/.+\.jpg$/);
        expect(existsSync(path.join(ROOT, "public", src))).toBe(true);
      }
    });
  });

  // No image on the site may come from the Cambridge-MT test Stems, nor carry their names.
  it("has no image file named after the test Stems", () => {
    for (const name of readdirSync(path.join(ROOT, "public", "images"))) {
      expect(name).not.toMatch(/scarlett|cambridge|mt-|band|drums|percussion|maracas|cabasa|elec|piano|stems-test/i);
    }
  });
});
