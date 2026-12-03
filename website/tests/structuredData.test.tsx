import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import Home from "@/app/page";
import { SHOTS } from "@/lib/screenshots";
import { SITE_DESCRIPTION, SITE_URL } from "@/lib/site";
import { softwareApplicationJsonLd } from "@/lib/structuredData";

const ROOT = path.resolve(__dirname, "..");
const html = renderToStaticMarkup(<Home />);
const blocks = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => m[1]);

describe("the page's structured data", () => {
  it("is one SoftwareApplication block on the page, the same as the one in lib/structuredData.ts", () => {
    expect(blocks).toHaveLength(1);
    expect(JSON.parse(blocks[0])).toEqual(softwareApplicationJsonLd());
    expect(softwareApplicationJsonLd()["@type"]).toBe("SoftwareApplication");
  });

  it("can't close its own script tag", () => {
    expect(blocks[0]).not.toMatch(/</);
  });

  it("restates what the page says: the name, the address, the description and the three platforms", () => {
    const data = softwareApplicationJsonLd();
    expect(data.name).toBe("SoundcheckPlayer");
    expect(data.url).toBe(SITE_URL);
    expect(data.description).toBe(SITE_DESCRIPTION);
    expect(data.operatingSystem).toBe("iOS 26, iPadOS 26, macOS 26");
    expect(data.author).toEqual({ "@type": "Person", name: "Eric Dahl" });
  });

  it("gives the OS versions the app is built for, from project.yml", () => {
    const project = readFileSync(path.join(ROOT, "..", "project.yml"), "utf8");
    const target = (os: string) => project.match(new RegExp(`^\\s+${os}: "(\\d+)\\.\\d+"`, "m"))?.[1];
    expect(softwareApplicationJsonLd().operatingSystem).toBe(
      `iOS ${target("iOS")}, iPadOS ${target("iOS")}, macOS ${target("macOS")}`,
    );
  });

  it("states no price, offer, rating, review or download link: the app has none yet", () => {
    const json = JSON.stringify(softwareApplicationJsonLd());
    expect(json).not.toMatch(/"(offers|price|priceCurrency|aggregateRating|review|ratingValue|installUrl|downloadUrl)"/);
    expect(json).not.toMatch(/apps\.apple\.com|testflight/i);
  });

  it("never calls the app Virtual Soundcheck, and never names the Cambridge-MT test Stems", () => {
    const json = JSON.stringify(softwareApplicationJsonLd());
    expect(json).not.toMatch(/Virtual Soundcheck/);
    expect(json).not.toMatch(/Scarlett|Maracas|Cabasa|Elec ?Piano|Percussion/);
  });

  it("lists the page's own screenshots, with their alt text as captions", () => {
    const shots = softwareApplicationJsonLd().screenshot;
    expect(shots).toHaveLength(Object.keys(SHOTS).length);
    for (const shot of shots) {
      expect(shot.url).toMatch(/^https:\/\/soundcheckplayer\.app\/images\/((takes|preview)|(ipad|iphone)-[a-z0-9-]+)-dark\.jpg$/);
      expect(existsSync(path.join(ROOT, "public", shot.url.replace(SITE_URL, "")))).toBe(true);
      expect(Object.values(SHOTS).map((s) => s.alt)).toContain(shot.caption);
    }
  });
});
