import { createHash } from "node:crypto";
import { existsSync, readFileSync } from "node:fs";
import path from "node:path";
import sitemap from "@/app/sitemap";
import { PAGE_DATES, SITE_WIDE_SOURCES } from "@/lib/pageDates";
import { CONTACT_EMAIL, SUPPORT_CONTACT_URL, TESTFLIGHT_URL, betaCta, showRecorderLink } from "@/lib/site";

const website = path.resolve(__dirname, "..");

describe("links to showrecorder.app", () => {
  it("carry the soundcheckplayer source and the landing campaign", () => {
    expect(showRecorderLink()).toBe("https://showrecorder.app/?utm_source=soundcheckplayer&utm_campaign=landing");
    expect(showRecorderLink("/support")).toBe(
      "https://showrecorder.app/support?utm_source=soundcheckplayer&utm_campaign=landing",
    );
  });
});

describe("the Get the beta button", () => {
  it("goes to the email sign-up while there is no public TestFlight link", () => {
    expect(betaCta(null)).toEqual({ href: "#beta", testflight: false });
  });

  it("goes to SoundcheckPlayer's public TestFlight link, now that v0.11.0 is open to external testers", () => {
    expect(TESTFLIGHT_URL).toBe("https://testflight.apple.com/join/4UMkNjRH");
    expect(betaCta()).toEqual({ href: "https://testflight.apple.com/join/4UMkNjRH", testflight: true });
  });

  it("goes to TestFlight once the link is set", () => {
    expect(betaCta("https://testflight.apple.com/join/abc123")).toEqual({
      href: "https://testflight.apple.com/join/abc123",
      testflight: true,
    });
  });
});

describe("the support contact", () => {
  it("is one address: SoundcheckPlayer's own mailbox", () => {
    expect(CONTACT_EMAIL).toBe("soundcheckplayer@ericdahl.dev");
    expect(SUPPORT_CONTACT_URL).toBe("mailto:soundcheckplayer@ericdahl.dev");
  });

  it("is no longer waiting on the owner's choice", () => {
    const source = readFileSync(path.resolve(__dirname, "..", "lib", "site.ts"), "utf8");
    expect(source).not.toMatch(/TODO/);
  });
});

describe("the sitemap", () => {
  it("lists the home page, /privacy, /support and /virtual-soundcheck, with no trailing slash on the pages", () => {
    const urls = sitemap().map((entry) => entry.url);
    expect(urls).toContain("https://soundcheckplayer.app/");
    expect(urls).toContain("https://soundcheckplayer.app/privacy");
    expect(urls).toContain("https://soundcheckplayer.app/support");
    expect(urls).toContain("https://soundcheckplayer.app/virtual-soundcheck");
  });
});

describe("the sitemap's last-edit dates", () => {
  it("gives every page a real date that is not in the future", () => {
    for (const entry of sitemap()) {
      expect(entry.lastModified, entry.url).toMatch(/^\d{4}-\d{2}-\d{2}$/);
      const time = Date.parse(`${entry.lastModified}T00:00:00Z`);
      expect(Number.isNaN(time), entry.url).toBe(false);
      expect(time, entry.url).toBeLessThanOrEqual(Date.now());
    }
  });

  it("are the dates in lib/pageDates.ts, one for each page", () => {
    const dates = Object.fromEntries(sitemap().map((entry) => [entry.url, entry.lastModified]));
    const recorded = Object.fromEntries(
      Object.entries(PAGE_DATES).map(([route, page]) => [`https://soundcheckplayer.app${route}`, page.lastModified]),
    );
    expect(dates).toEqual(recorded);
  });

  // The check that keeps a date from going stale: an edit to a page's sources changes the fingerprint.
  it.each(Object.entries(PAGE_DATES))("%s has not changed since its date was set", (route, page) => {
    const hash = createHash("sha256");
    for (const source of page.sources) {
      hash.update(`${source}\n`).update(readFileSync(path.resolve(website, source)));
    }
    const fingerprint = hash.digest("hex").slice(0, 16);
    expect(
      fingerprint,
      `${route} changed. In lib/pageDates.ts set its fingerprint to "${fingerprint}" and its lastModified to the day of the edit.`,
    ).toBe(page.fingerprint);
  });

  // A page's own words can live in a file it imports. Each such file is one of its sources, or is site-wide.
  it.each(Object.entries(PAGE_DATES))("%s counts every file its page imports", (_route, page) => {
    const pageSource = readFileSync(path.resolve(website, page.sources[0]), "utf8");
    const imports = [...pageSource.matchAll(/from "@\/([^"]+)"/g)].map(([, name]) =>
      [`${name}.ts`, `${name}.tsx`].find((file) => existsSync(path.resolve(website, file))),
    );
    expect(imports.length).toBeGreaterThan(0);
    for (const file of imports) {
      expect([...page.sources, ...SITE_WIDE_SOURCES]).toContain(file);
    }
  });
});
