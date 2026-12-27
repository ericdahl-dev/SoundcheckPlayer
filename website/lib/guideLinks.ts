import { GUIDES_BY_MIXER, PAGE_PATH } from "@/lib/virtualSoundcheck";

// Every guide page, for the header's Guides panel and the footer's Guides column (components/SiteHeader.tsx,
// SiteFooter.tsx): the main guide, the guides by Mixer, then the other guides. `group` is the panel's column.
export const GUIDE_PAGES: (Omit<(typeof GUIDES_BY_MIXER)[number], "note"> & { group: "mixer" | "guide"; footer: string })[] = [
  { href: PAGE_PATH, text: "How to do a virtual soundcheck", menu: "Step by step, for USB Mixers", group: "guide", footer: "Virtual soundcheck guide" },
  ...GUIDES_BY_MIXER.map(({ href, text, menu }) => ({ href, text, menu, group: "mixer" as const, footer: text })),
  {
    href: "/virtual-soundcheck/iphone",
    text: "On an iPhone, without a laptop",
    menu: "Play the show from your phone",
    group: "guide",
    footer: "On an iPhone, no laptop",
  },
  {
    href: "/virtual-soundcheck/export-stems-from-daw",
    text: "Export Stems from a DAW",
    menu: "One numbered file for each channel",
    group: "guide",
    footer: "Export Stems from a DAW",
  },
];

// Site-wide (lib/pageDates.ts, SITE_WIDE_SOURCES): a change to the menus moves no page's date. tests/guidesNav.test.tsx
// checks that it lists every guide page in the sitemap.
