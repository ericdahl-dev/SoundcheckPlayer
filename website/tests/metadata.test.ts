import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { metadata } from "@/app/layout";
import { OG_IMAGE } from "@/lib/metadata";
import { SITE_DESCRIPTION, SITE_URL } from "@/lib/site";

const ROOT = path.resolve(__dirname, "..");

// A PNG's width and height are the two 4-byte numbers after the 16-byte signature and IHDR header.
function pngSize(file: string): { width: number; height: number } {
  const png = readFileSync(file);
  return { width: png.readUInt32BE(16), height: png.readUInt32BE(20) };
}

describe("the page's metadata", () => {
  it("has a title and a description short enough for a search result", () => {
    expect(String(metadata.title).length).toBeLessThanOrEqual(60);
    expect(metadata.description).toBe(SITE_DESCRIPTION);
    expect(SITE_DESCRIPTION.length).toBeLessThanOrEqual(155);
  });

  it("points its canonical address at the site itself", () => {
    expect(String(metadata.metadataBase)).toBe(`${SITE_URL}/`);
    expect(metadata.alternates?.canonical).toBe("/");
  });

  // "virtual soundcheck" is what people search for (Eric, 2026-12-03), so the title and the description lead with it.
  it("says virtual soundcheck in the title and the description", () => {
    expect(String(metadata.title)).toMatch(/^SoundcheckPlayer: virtual soundcheck /);
    expect(String(metadata.title)).toMatch(/iPhone/);
    expect(SITE_DESCRIPTION).toMatch(/^Virtual soundcheck app for iPhone, iPad and Mac/);
    expect(SITE_DESCRIPTION).toMatch(/XR18/);
  });

  // It is Yamaha's US trademark: a description of what the app does, never its name, and no hint of a link to Yamaha.
  it("uses it as a description, never as the app's name, and never names Yamaha", () => {
    for (const text of [String(metadata.title), SITE_DESCRIPTION, OG_IMAGE.alt]) {
      expect(text).not.toMatch(/Virtual Soundcheck/);
      expect(text).not.toMatch(/Yamaha|®|™/);
    }
    const og = metadata.openGraph as { siteName?: string };
    expect(metadata.applicationName).toBe("SoundcheckPlayer");
    expect(og.siteName).toBe("SoundcheckPlayer");
  });
});

describe("the share image", () => {
  // Facebook caches a share image by its URL, so a changed image gets a new file name (scripts/og-image.sh makes it).
  it("is a 1200 x 630 PNG in public/", () => {
    const file = path.join(ROOT, "public", OG_IMAGE.url);
    expect(existsSync(file)).toBe(true);
    expect(pngSize(file)).toEqual({ width: 1200, height: 630 });
    expect(OG_IMAGE).toMatchObject({ url: "/og-image-vsc.png", width: 1200, height: 630 });
  });

  it("says virtual soundcheck in its alt text, like the image's subtitle", () => {
    expect(OG_IMAGE.alt).toBe("SoundcheckPlayer: virtual soundcheck from your iPhone.");
  });

  it("is on the Open Graph card", () => {
    const og = metadata.openGraph as { images?: unknown; locale?: string };
    expect(og.images).toEqual([OG_IMAGE]);
    expect(og.locale).toBe("en_US");
  });

  it("is on a large Twitter card, with alt text", () => {
    const twitter = metadata.twitter as { card?: string; images?: unknown };
    expect(twitter.card).toBe("summary_large_image");
    expect(twitter.images).toEqual([{ url: OG_IMAGE.url, alt: OG_IMAGE.alt }]);
  });
});
