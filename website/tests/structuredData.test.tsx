import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import Home from "@/app/page";
import { SHOTS } from "@/lib/screenshots";
import { SITE_DESCRIPTION, SITE_URL } from "@/lib/site";
import { questions } from "@/lib/questions";
import { homeFaqJsonLd, softwareApplicationJsonLd, websiteJsonLd } from "@/lib/structuredData";

const ROOT = path.resolve(__dirname, "..");
const html = renderToStaticMarkup(<Home />);
const blocks = [...html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => m[1]);
const parsed = blocks.map((block) => JSON.parse(block));
const byType = (type: string) => parsed.find((block) => block["@type"] === type);

describe("the page's structured data", () => {
  it("is a SoftwareApplication, a WebSite and an FAQPage block, the same as the ones in lib/structuredData.ts", () => {
    expect(blocks).toHaveLength(3);
    expect(parsed.map((block) => block["@type"])).toEqual(["SoftwareApplication", "WebSite", "FAQPage"]);
    expect(byType("SoftwareApplication")).toEqual(softwareApplicationJsonLd());
    expect(byType("WebSite")).toEqual(websiteJsonLd());
    expect(byType("FAQPage")).toEqual(homeFaqJsonLd());
  });

  it("can't close its own script tag", () => {
    for (const block of blocks) expect(block).not.toMatch(/</);
  });

  // The site name Google shows in results comes from WebSite data. "Soundcheck Player", two words, is how people
  // may type the name.
  it("names the site SoundcheckPlayer, also known as Soundcheck Player, at its address", () => {
    expect(websiteJsonLd()).toEqual({
      "@context": "https://schema.org",
      "@type": "WebSite",
      name: "SoundcheckPlayer",
      alternateName: ["Soundcheck Player"],
      url: SITE_URL,
      publisher: { "@type": "Person", name: "Eric Dahl" },
    });
  });

  // The home page prints these questions (lib/questions.ts), so they are marked up as an FAQPage, word for word.
  it("marks up the home page's questions as an FAQPage, word for word what the page shows", () => {
    const faq = homeFaqJsonLd();
    const shown = questions();
    expect(faq.mainEntity).toHaveLength(shown.length);
    shown.forEach((q, i) => {
      expect(faq.mainEntity[i]).toEqual({ "@type": "Question", name: q.q, acceptedAnswer: { "@type": "Answer", text: q.a } });
      expect(html).toContain(`<h3>${q.q.replace(/'/g, "&#x27;")}</h3>`);
    });
    expect(JSON.stringify(faq)).not.toMatch(/"(offers|price|aggregateRating|review|ratingValue)"/);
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
