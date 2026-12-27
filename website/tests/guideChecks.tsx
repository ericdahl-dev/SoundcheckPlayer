import { describe, expect, it } from "vitest";
import type { Metadata } from "next";
import sitemap from "@/app/sitemap";
import { type Guide, guideBreadcrumbJsonLd, guideFaqJsonLd, guideHowToJsonLd, plain } from "@/lib/guide";
import { llmsTxt } from "@/lib/llms";
import { PAGE_DATES } from "@/lib/pageDates";
import { expectNoInventedClaims, renderPage } from "./render";

// The checks every guide under /virtual-soundcheck shares (lib/guides/*.ts, drawn by components/GuidePage.tsx). Each
// guide's own test file calls this, then checks its own facts.
// Eric, 2026-12-20: SoundcheckPlayer has been run on a real MR18, but nobody recorded which device played into it. This
// catches a sentence that names an iPhone, an iPad or a Mac after the MR18, or that puts the MR18 beside the XR18
// ("XR18 and MR18", "both"). It does not catch a device named before the MR18; the copy and review cover that.
export const MR18_TIED_TO_A_DEVICE = /XR18 (and|or) (a real )?MR18|\bboth\b|MR18[^.]*\b(iPhone|iPad|Mac)\b/i;

export function describeGuide(
  { guide, page: element, metadata, campaign }: { guide: Guide; page: React.ReactElement; metadata: Metadata; campaign: string },
) {
  const page = renderPage(element);
  const blocks = [...page.html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) =>
    JSON.parse(m[1]),
  );
  const howTo = blocks.find((block) => block["@type"] === "HowTo");
  const faqPage = blocks.find((block) => block["@type"] === "FAQPage");
  const breadcrumbs = blocks.find((block) => block["@type"] === "BreadcrumbList");

  describe(`the guide at ${guide.path}`, () => {
    it("renders one H1, its title, which says virtual soundcheck", () => {
      expect(page.html.match(/<h1/g)).toHaveLength(1);
      expect(page.main).toContain(`>${guide.title}</h1>`);
      expect(guide.title).toMatch(/virtual soundcheck/);
    });

    it("has its own title, description and canonical address", () => {
      // The search title (the H1 unless the guide sets `searchTitle`), with " - SoundcheckPlayer" only if both fit in 60.
      const name = guide.searchTitle ?? guide.title;
      expect([name, `${name} - SoundcheckPlayer`]).toContain(metadata.title);
      expect(name).toMatch(/virtual soundcheck/i);
      expect(name).not.toMatch(/Virtual Soundcheck/);
      expect(String(metadata.description).length).toBeLessThanOrEqual(155);
      expect(String(metadata.description).length).toBeGreaterThan(70);
      expect(String(metadata.title).length).toBeLessThanOrEqual(60);
      expect(metadata.alternates?.canonical).toBe(guide.path);
      expect(metadata.openGraph).toMatchObject({ url: guide.path });
    });

    it("marks up the steps as a HowTo whose text is the text on the page", () => {
      expect(howTo).toEqual(guideHowToJsonLd(guide.howTo.title, guide.howTo.steps));
      expect(howTo.name).toBe(guide.howTo.title);
      guide.howTo.steps.forEach((step, i) => {
        expect(howTo.step[i]).toMatchObject({ position: i + 1, name: step.name, text: plain(step.text) });
        expect(page.text).toContain(step.name);
        expect(page.text).toContain(plain(step.text));
      });
      expect(page.main.match(/<li class="step"/g)).toHaveLength(guide.howTo.steps.length);
    });

    it("marks up the questions as an FAQPage whose words are the words on the page", () => {
      expect(faqPage).toEqual(guideFaqJsonLd(guide.faq));
      expect(guide.faq.length).toBeGreaterThanOrEqual(4);
      guide.faq.forEach((entry, i) => {
        expect(faqPage.mainEntity[i].name).toBe(entry.question);
        expect(page.text).toContain(entry.question);
        expect(page.text).toContain(plain(entry.answer));
      });
      expect(guide.faq.at(-1)?.id).toBe("get");
      expect(page.hrefs).toContain("https://testflight.apple.com/join/4UMkNjRH");
    });

    // Home > How to do a virtual soundcheck > this guide: the link above the H1, then the H1.
    it("marks up where it sits as a BreadcrumbList that matches the link above its title", () => {
      expect(breadcrumbs).toEqual(guideBreadcrumbJsonLd(guide));
      expect(breadcrumbs.itemListElement).toEqual([
        { "@type": "ListItem", position: 1, name: "SoundcheckPlayer", item: "https://soundcheckplayer.app/" },
        { "@type": "ListItem", position: 2, name: "How to do a virtual soundcheck", item: "https://soundcheckplayer.app/virtual-soundcheck" },
        { "@type": "ListItem", position: 3, name: guide.title, item: `https://soundcheckplayer.app${guide.path}` },
      ]);
      expect(page.main).toMatch(/<a href="\/virtual-soundcheck">How to do a virtual soundcheck<\/a>/);
    });

    it("escapes the structured data so no text can close its script tag", () => {
      for (const m of page.html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)) {
        expect(m[1]).not.toContain("<");
      }
    });

    it("lists its sources, each a link, and links back to the main guide", () => {
      expect(guide.sources.length).toBeGreaterThan(0);
      for (const source of guide.sources) {
        expect(source.href).toMatch(/^https:\/\//);
        expect(page.hrefs).toContain(source.href);
      }
      expect(page.main).toMatch(/href="\/virtual-soundcheck"/);
    });

    it("tags every link to showrecorder.app with this page's campaign, and prints no bare address", () => {
      const sr = page.hrefs.filter((h) => h.includes("showrecorder.app"));
      expect(sr.length).toBeGreaterThan(0);
      for (const h of sr) expect(h).toMatch(new RegExp(`\\?utm_source=soundcheckplayer&utm_campaign=${campaign}$`));
      expect(page.hrefs.some((h) => h.includes("apps.apple.com"))).toBe(false);
      expect(page.text).not.toMatch(/https?:\/\//);
      // Every [words](href) became a link: none is left as text.
      expect(page.text).not.toMatch(/\]\(/);
    });

    it("carries the trademark notes", () => {
      expect(page.text).toMatch(/"virtual soundcheck" is used here only to describe playing a recording back through a Mixer\./);
      expect(page.text).toMatch(/SoundcheckPlayer is not affiliated with Yamaha\./);
    });

    it("claims nothing that was not checked, and promises nothing", () => {
      expectNoInventedClaims(page.text);
      expect(page.text).not.toMatch(/coming soon|planned|roadmap|will support|in a future|later version|soon\b/i);
      expect(page.text).not.toMatch(/works with (any|every|all)|all mixers|fully tested|guarantee/i);
      // Tested hardware: an XR18, from an iPhone and from a Mac (Eric, 2026-12-03), and an MR18 (Eric, 2026-12-20).
      // A sentence that says "tested" or "run on" about anything else says it was not.
      for (const sentence of page.text.split(/(?<=[.?])\s+/)) {
        // A question claims nothing; its answer, a statement, is checked.
        if (sentence.endsWith("?") || !/\btested\b|\bbeen run\b|\brun on\b/i.test(sentence)) continue;
        if (/iPad|X32|M32|WING/.test(sentence)) expect(sentence).toMatch(/\bnot\b|\bno\b|\bnobody\b/i);
        // Which device played into the MR18 was not recorded: never tie the MR18 to an iPhone, an iPad or a Mac.
        if (/MR18/.test(sentence)) expect(sentence).not.toMatch(MR18_TIED_TO_A_DEVICE);
      }
      // The iPad is never called tested at all, even in the negative: "not confirmed" (as on /support).
      for (const sentence of page.text.split(/[.?] /).filter((s) => /iPad/.test(s))) expect(sentence).not.toMatch(/\btested\b/i);
    });

    it('writes "virtual soundcheck" in lowercase, with no em dashes or exclamation points', () => {
      expect(page.main).not.toMatch(/Virtual soundcheck|Virtual Soundcheck|VIRTUAL SOUNDCHECK/);
      expect(page.html).not.toMatch(/—/);
      expect(page.text).not.toMatch(/!/);
    });

    it("is in the sitemap, has a page date, and is listed in llms.txt", () => {
      expect(sitemap().map((entry) => entry.url)).toContain(`https://soundcheckplayer.app${guide.path}`);
      expect(PAGE_DATES[guide.path]).toBeDefined();
      expect(llmsTxt()).toContain(`](https://soundcheckplayer.app${guide.path})`);
    });
  });

  return page;
}
