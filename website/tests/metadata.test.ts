import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { metadata } from "@/app/layout";
import { metadata as privacyMetadata } from "@/app/privacy/page";
import { metadata as supportMetadata } from "@/app/support/page";
import { metadata as guideMetadata } from "@/app/virtual-soundcheck/page";
import { metadata as iphoneMetadata } from "@/app/virtual-soundcheck/iphone/page";
import { metadata as exportStemsMetadata } from "@/app/virtual-soundcheck/export-stems-from-daw/page";
import { metadata as wingMetadata } from "@/app/virtual-soundcheck/wing/page";
import { metadata as x32Metadata } from "@/app/virtual-soundcheck/x32/page";
import { metadata as xr18Metadata } from "@/app/virtual-soundcheck/xr18/page";
import sitemap from "@/app/sitemap";
import { pageMetadata } from "@/lib/pageMetadata";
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

// Search results cut a title at about 60 characters, more often on a phone (most of the site's search visits). Every
// page's whole title fits; where the name and " - SoundcheckPlayer" together would not, the name stands alone.
describe("every page's title", () => {
  const titles: Record<string, unknown> = {
    "/": metadata.title,
    "/privacy": privacyMetadata.title,
    "/support": supportMetadata.title,
    "/virtual-soundcheck": guideMetadata.title,
    "/virtual-soundcheck/xr18": xr18Metadata.title,
    "/virtual-soundcheck/x32": x32Metadata.title,
    "/virtual-soundcheck/wing": wingMetadata.title,
    "/virtual-soundcheck/iphone": iphoneMetadata.title,
    "/virtual-soundcheck/export-stems-from-daw": exportStemsMetadata.title,
  };

  it("covers every page in the sitemap", () => {
    const routes = sitemap().map((entry) => entry.url.replace("https://soundcheckplayer.app", "") || "/");
    expect(Object.keys(titles).sort()).toEqual(routes.sort());
  });

  it.each(Object.entries(titles))("%s has a title of 60 characters or fewer", (_route, title) => {
    expect(typeof title).toBe("string");
    expect(String(title).length).toBeLessThanOrEqual(60);
  });

  it("keeps the site name after a short name, and drops it when the two would run past 60", () => {
    const short = pageMetadata(metadata, { name: "Privacy", description: "d", path: "/privacy" });
    expect(short.title).toBe("Privacy - SoundcheckPlayer");
    const name = "XR18 and MR18 virtual soundcheck from iPhone or Mac";
    const long = pageMetadata(metadata, { name, description: "d", path: "/x" });
    expect(long.title).toBe(name);
    expect(long.openGraph).toMatchObject({ title: name });
    expect(long.twitter).toMatchObject({ title: name });
  });

  it("gives the four guides by Mixer and phone their search titles", () => {
    expect(xr18Metadata.title).toBe("XR18 and MR18 virtual soundcheck from iPhone or Mac");
    expect(x32Metadata.title).toBe("X32 and M32 virtual soundcheck from iPhone or Mac");
    expect(wingMetadata.title).toBe("Behringer WING virtual soundcheck from iPhone or Mac");
    expect(iphoneMetadata.title).toBe("Virtual soundcheck on an iPhone, without a laptop");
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
