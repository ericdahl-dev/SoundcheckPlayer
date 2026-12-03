import { readFileSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import Home from "@/app/page";

// The header and the hero title sit where showrecorder.app's do (#100): its layout values, copied from its
// website/app/globals.css and home.css. A change here should be a change there first.
const css = readFileSync(path.resolve(__dirname, "../app/globals.css"), "utf8");
const html = renderToStaticMarkup(<Home />);

describe("the layout matches showrecorder.app", () => {
  it("uses its content width and side padding (16, 24 and 32 px)", () => {
    expect(css).toContain("max-width: calc(1120px + 2 * var(--gutter));");
    expect(css).toMatch(/--gutter: 16px;[\s\S]*--gutter: 24px;[\s\S]*--gutter: 32px;/);
  });

  it("has its 64 px header, sticky from 768 px", () => {
    expect(css).toContain("--header-h: 64px;");
    expect(css).toMatch(/@media \(min-width: 768px\) \{\s*\.site-header \{\s*position: sticky;/);
  });

  it("uses its type scale", () => {
    expect(css).toContain("--text-display-s: clamp(2.25rem, 2.6vw + 1.2rem, 3.75rem);");
    expect(css).toContain("--text-section: clamp(2rem, 2.5vw + 1rem, 3.25rem);");
    expect(css).toContain("--text-lead: clamp(1.125rem, 0.35vw + 1rem, 1.3125rem);");
    expect(css).toMatch(/body \{[^}]*font-size: 17px;/);
  });

  it("starts the hero with the title, and the line under it is not a heading", () => {
    const hero = html.slice(html.indexOf('class="hero-copy"'));
    expect(hero.indexOf("<h1")).toBeLessThan(hero.indexOf('class="eyebrow"'));
    expect(html).toMatch(/<p class="eyebrow">/);
    expect(html.match(/<h1/g)).toHaveLength(1);
  });
});
