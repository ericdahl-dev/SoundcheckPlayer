// Each page's last-edit date, for the sitemap's <lastmod>. Written by hand, because the Docker build has no git
// history to read a date from, and a build-time date would be wrong.
//
// `sources` are the files that hold the page's own words: the page first, then what it prints. `fingerprint` is a
// hash of them. When a source changes, tests/site.test.ts fails and prints the new fingerprint: set it here, and set
// `lastModified` to the day of the edit (YYYY-MM-DD). A change that readers can't see, such as a comment, may keep
// its date.
export type PageDate = { lastModified: string; sources: string[]; fingerprint: string };

export const PAGE_DATES: Record<string, PageDate> = {
  "/": {
    lastModified: "2026-12-05",
    sources: [
      "app/page.tsx",
      "components/BetaSignup.tsx",
      "components/Screenshot.tsx",
      "lib/privacy.ts",
      "lib/questions.ts",
      "lib/screenshots.ts",
    ],
    fingerprint: "6ff85a9cbd2153ef",
  },
  "/privacy": {
    lastModified: "2026-12-03",
    sources: ["app/privacy/page.tsx", "lib/privacy.ts"],
    fingerprint: "f5fb58e22e924264",
  },
  "/support": {
    lastModified: "2026-12-05",
    sources: ["app/support/page.tsx", "components/ChatButton.tsx", "lib/faq.ts"],
    fingerprint: "d76548c193be6943",
  },
  "/virtual-soundcheck": {
    lastModified: "2026-12-05",
    sources: [
      "app/virtual-soundcheck/page.tsx",
      "components/GuidePage.tsx",
      "components/GuideStep.tsx",
      "components/Rich.tsx",
      "components/Screenshot.tsx",
      "lib/guide.ts",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "dbb46ad7f10460b7",
  },
  "/virtual-soundcheck/xr18": {
    lastModified: "2026-12-05",
    sources: [
      "app/virtual-soundcheck/xr18/page.tsx",
      "components/GuidePage.tsx",
      "components/GuideStep.tsx",
      "components/Rich.tsx",
      "components/Screenshot.tsx",
      "lib/guide.ts",
      "lib/guides/xr18.ts",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "1e7bdbd3bc98af22",
  },
  "/virtual-soundcheck/x32": {
    lastModified: "2026-12-05",
    sources: [
      "app/virtual-soundcheck/x32/page.tsx",
      "components/GuidePage.tsx",
      "components/GuideStep.tsx",
      "components/Rich.tsx",
      "components/Screenshot.tsx",
      "lib/guide.ts",
      "lib/guides/x32.ts",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "9c256c753965db92",
  },
  "/virtual-soundcheck/wing": {
    lastModified: "2026-12-05",
    sources: [
      "app/virtual-soundcheck/wing/page.tsx",
      "components/GuidePage.tsx",
      "components/GuideStep.tsx",
      "components/Rich.tsx",
      "components/Screenshot.tsx",
      "lib/guide.ts",
      "lib/guides/wing.ts",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "1d931a4a16b81253",
  },
};

// Files every page shares. A change to one of them is not an edit to any one page, so it moves no date.
export const SITE_WIDE_SOURCES = [
  "app/layout.tsx",
  "components/SiteFooter.tsx",
  "components/SiteHeader.tsx",
  "lib/pageMetadata.ts",
  "lib/site.ts",
  "lib/structuredData.ts",
];
