import Home from "@/app/page";
import sitemap from "@/app/sitemap";
import SupportPage from "@/app/support/page";
import { GUIDE_PAGES } from "@/lib/guideLinks";
import { renderPage } from "./render";

// The Guides group (plan item 8, Eric's OK on 2026-12-05 with a preview first): every guide page, reached from the
// header's Guides panel and the footer's Guides column on every page, from one list (GUIDE_PAGES), so a new guide
// can't be left out of either.

const home = renderPage(<Home />);
const support = renderPage(<SupportPage />);
const header = (html: string) => html.match(/<header[\s\S]*?<\/header>/)?.[0] ?? "";
const guideUrls = sitemap()
  .map((entry) => entry.url.replace("https://soundcheckplayer.app", ""))
  .filter((p) => p.startsWith("/virtual-soundcheck"));

describe("the Guides group in the header and footer", () => {
  it("lists every guide page in the sitemap, the main guide first", () => {
    expect(GUIDE_PAGES.map((g) => g.href).sort()).toEqual([...guideUrls].sort());
    expect(GUIDE_PAGES[0].href).toBe("/virtual-soundcheck");
  });

  it("opens a Guides panel from the header, with the guides by Mixer and the other guides", () => {
    for (const page of [home, support]) {
      const nav = header(page.html);
      const item = nav.match(/<div class="nav__item">\s*<a class="nav__link" href="\/virtual-soundcheck"[^>]*>Guides[\s\S]*?<\/div>\s*<\/div>\s*<\/div>/)?.[0] ?? "";
      expect(item).toMatch(/<p class="t-label">By Mixer<\/p>/);
      expect(item).toMatch(/<p class="t-label">Guides<\/p>/);
      for (const guide of GUIDE_PAGES) expect(item).toContain(`href="${guide.href}"`);
      expect(item).toMatch(/<svg class="chev"/);
    }
  });

  it("marks the Guides link current on a guide page only", () => {
    expect(header(home.html)).not.toMatch(/href="\/virtual-soundcheck" aria-current="page"/);
  });

  it("has a Guides column in the footer with every guide, and Help keeps Support and Privacy", () => {
    for (const page of [home, support]) {
      const col = page.footer.match(/<h3>Guides<\/h3>[\s\S]*?<\/ul>/)?.[0] ?? "";
      for (const guide of GUIDE_PAGES) expect(col).toContain(`href="${guide.href}"`);
      expect(col).toMatch(/href="\/virtual-soundcheck"[^>]*>Virtual soundcheck guide</);
      const help = page.footer.match(/<h3>Help<\/h3>[\s\S]*?<\/ul>/)?.[0] ?? "";
      expect(help).toMatch(/href="\/support"/);
      expect(help).toMatch(/href="\/privacy"/);
    }
  });

  it("no longer calls the main guide XR18-only in the App panel", () => {
    expect(header(home.html)).not.toMatch(/Step by step with an XR18/);
  });

  it("names WING in the footer's trademark line, now that it is in the footer", () => {
    expect(home.footer).toMatch(/X Air, XR18, MR18, X32, M32 and WING are trademarks of their owners/);
  });

  it("says nothing more about a Mixer in the menu than its guide says: switching only for the XR18, the X32's in the iPhone and iPad beta", () => {
    for (const guide of GUIDE_PAGES) {
      if (/x32/.test(guide.href)) expect(guide.menu).toMatch(/in the iPhone and iPad beta/);
      if (/wing/.test(guide.href)) expect(guide.menu).not.toMatch(/switch/i);
      expect(guide.menu).not.toMatch(/tested|!|—/i);
    }
  });
});
