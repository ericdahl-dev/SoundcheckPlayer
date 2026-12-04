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
    lastModified: "2026-12-03",
    sources: [
      "app/page.tsx",
      "components/BetaSignup.tsx",
      "components/Screenshot.tsx",
      "lib/privacy.ts",
      "lib/questions.ts",
      "lib/screenshots.ts",
    ],
    fingerprint: "721337e2f1b1e891",
  },
  "/privacy": {
    lastModified: "2026-12-03",
    sources: ["app/privacy/page.tsx", "lib/privacy.ts"],
    fingerprint: "f5fb58e22e924264",
  },
  "/support": {
    lastModified: "2026-12-03",
    sources: ["app/support/page.tsx", "components/ChatButton.tsx", "lib/faq.ts"],
    fingerprint: "ed7a349d470ea8d2",
  },
  "/virtual-soundcheck": {
    lastModified: "2026-12-03",
    sources: [
      "app/virtual-soundcheck/page.tsx",
      "components/GuideStep.tsx",
      "components/Screenshot.tsx",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "1fd711d9658a6fc5",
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
