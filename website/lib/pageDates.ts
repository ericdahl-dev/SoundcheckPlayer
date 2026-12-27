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
    lastModified: "2026-12-27",
    sources: [
      "app/page.tsx",
      "components/BetaSignup.tsx",
      "components/Screenshot.tsx",
      "lib/privacy.ts",
      "lib/questions.ts",
      "lib/screenshots.ts",
    ],
    fingerprint: "ed2610c39df4a5a8",
  },
  "/privacy": {
    lastModified: "2026-12-03",
    sources: ["app/privacy/page.tsx", "lib/privacy.ts"],
    fingerprint: "f5fb58e22e924264",
  },
  "/support": {
    lastModified: "2026-12-27",
    sources: ["app/support/page.tsx", "components/ChatButton.tsx", "lib/faq.ts"],
    fingerprint: "52f08b385d8301da",
  },
  "/virtual-soundcheck": {
    lastModified: "2026-12-27",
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
    fingerprint: "5ce91d485d48dd33",
  },
  "/virtual-soundcheck/xr18": {
    lastModified: "2026-12-27",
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
    fingerprint: "13345e8482bf8ee5",
  },
  "/virtual-soundcheck/x32": {
    lastModified: "2026-12-12",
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
    fingerprint: "8ec6c94df0178662",
  },
  "/virtual-soundcheck/wing": {
    lastModified: "2026-12-12",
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
    fingerprint: "2a6254088ab7bc58",
  },
  "/virtual-soundcheck/iphone": {
    lastModified: "2026-12-27",
    sources: [
      "app/virtual-soundcheck/iphone/page.tsx",
      "components/GuidePage.tsx",
      "components/GuideStep.tsx",
      "components/Rich.tsx",
      "components/Screenshot.tsx",
      "lib/guide.ts",
      "lib/guides/iphone.ts",
      "lib/questions.ts",
      "lib/screenshots.ts",
      "lib/virtualSoundcheck.ts",
    ],
    fingerprint: "15341896ea68e686",
  },
};

// Files every page shares. A change to one of them is not an edit to any one page, so it moves no date.
export const SITE_WIDE_SOURCES = [
  "app/layout.tsx",
  "components/SiteFooter.tsx",
  "components/SiteHeader.tsx",
  "lib/guideLinks.ts",
  "lib/pageMetadata.ts",
  "lib/site.ts",
  "lib/structuredData.ts",
];
