import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import RootLayout, { KIT_CSS } from "@/app/layout";
import Home from "@/app/page";

// The site is built on the taste kit (public/assets, copied unchanged from the design-taste-frontend skill): its
// tokens, grid, nav, buttons, footer and motion. These tests hold the page to the kit's frame: the files it loads
// exist, the page declares itself, the hero enters, and every section sits in one .wrap.
const ROOT = path.resolve(__dirname, "..");
const html = renderToStaticMarkup(
  <RootLayout>
    <Home />
  </RootLayout>,
);
const css = readFileSync(path.resolve(ROOT, "app/globals.css"), "utf8");
const main = html.match(/<main[\s\S]*?<\/main>/)?.[0] ?? "";

describe("the page is built on the taste kit", () => {
  it("loads the kit's stylesheets and scripts, and every one is in public/", () => {
    expect(KIT_CSS.length).toBeGreaterThanOrEqual(5);
    for (const href of KIT_CSS) {
      expect(html).toContain(`href="${href}"`);
      expect(existsSync(path.join(ROOT, "public", href))).toBe(true);
    }
    for (const src of ["/assets/system.js", "/assets/motion/motion.js", "/assets/layout/layout.js"]) {
      expect(existsSync(path.join(ROOT, "public", src))).toBe(true);
    }
  });

  it("declares a software page, its radius and its buttons on <html>", () => {
    expect(html).toMatch(/<html lang="en" data-type="software" data-radius="soft"[^>]*data-buttons="arrow"/);
  });

  it("serves its one typeface from this site, so no font request goes to another company", () => {
    expect(html).toMatch(/url\(&quot;\/fonts\/outfit-latin\.woff2&quot;\)|url\("\/fonts\/outfit-latin\.woff2"\)/);
    expect(existsSync(path.join(ROOT, "public/fonts/outfit-latin.woff2"))).toBe(true);
    expect(html).not.toMatch(/fonts\.googleapis|fonts\.gstatic/);
    expect(html).toMatch(/--font-text: (&quot;|")Outfit/);
  });

  it("enters the hero once on load, from a class set before the first paint", () => {
    expect(html).toMatch(/<section class="hero hero--triptych"[^>]*data-enter/);
    expect(html).toMatch(/classList\.add\('m-enter','mo-js'\)/);
  });

  it("has one h1, and each section of the page is one .wrap with its heading", () => {
    expect(html.match(/<h1/g)).toHaveLength(1);
    const sections = main.split(/<section /).slice(1);
    expect(sections.length).toBeGreaterThanOrEqual(7);
    for (const section of sections) expect(section).toMatch(/^[^>]*>\s*<div class="wrap/);
  });

  it("keeps a skip link to the main content, the first thing a keyboard reaches", () => {
    expect(html).toMatch(/<a class="skip-link" href="#main"/);
    expect(main).toMatch(/<main[^>]*id="main"/);
  });

  it("shows where keyboard focus is on links, buttons and the email field", () => {
    expect(css + readFileSync(path.join(ROOT, "public/assets/system.css"), "utf8")).toMatch(/:focus-visible/);
  });
});
