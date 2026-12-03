import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import { renderToStaticMarkup } from "react-dom/server";
import NotFound, { metadata } from "@/app/not-found";

const ROOT = path.resolve(__dirname, "..");
const html = renderToStaticMarkup(<NotFound />);
const nginx = readFileSync(path.join(ROOT, "nginx.conf"), "utf8");

describe("the not-found page", () => {
  it("says the page is missing, in one heading, and links to the home page", () => {
    expect(html.match(/<h1/g)).toHaveLength(1);
    expect(html).toMatch(/<h1[^>]*>Page not found<\/h1>/);
    expect(html).toMatch(/<a[^>]*href="\/"[^>]*>Go to the home page<\/a>/);
    expect(html).toMatch(/<main[^>]*id="main"/);
  });

  it("has its own title, and no canonical address or share card of the home page", () => {
    expect(metadata.title).toEqual({ absolute: "Page not found - SoundcheckPlayer" });
    expect(metadata.alternates).toEqual({ canonical: null });
    expect(metadata.openGraph).toBeNull();
    expect(metadata.twitter).toBeNull();
  });

  it("uses plain sentences: no exclamation points or em dashes", () => {
    expect(html).not.toMatch(/!|—/);
  });
});

describe("nginx, for addresses that are not pages", () => {
  it("answers /404 and /_not-found with a 404 status, not the 404 page as a normal page", () => {
    expect(nginx).toMatch(/location = \/404\s*\{\s*return 404;\s*\}/);
    expect(nginx).toMatch(/location = \/_not-found\s*\{\s*return 404;\s*\}/);
    expect(nginx).toMatch(/location = \/404\.html\s*\{\s*internal;\s*\}/);
  });

  it("does not try a folder, so /images and /_next are a 404 and not a redirect to a 403", () => {
    const catchAll = nginx.match(/location \/ \{[\s\S]*?\}/)?.[0] ?? "";
    expect(catchAll).toMatch(/try_files \$uri \$uri\.html =404;/);
  });

  // Without "$uri/" the catch-all no longer finds the home page (CI's Docker step caught it), so "/" has its own rule.
  it("serves the home page from index.html with a rule of its own", () => {
    expect(nginx).toMatch(/location = \/ \{\s*try_files \/index\.html =404;\s*\}/);
  });
});

describe("the favicon", () => {
  it("is also served at /favicon.ico, where crawlers ask for it", () => {
    const ico = readFileSync(path.join(ROOT, "app", "favicon.ico"));
    expect(existsSync(path.join(ROOT, "app", "favicon.ico"))).toBe(true);
    // An .ico file starts 00 00 01 00.
    expect([...ico.subarray(0, 4)]).toEqual([0, 0, 1, 0]);
  });
});
