# soundcheckplayer.app: "More information sections, like how ShowRecorder has"

Research notes, 2026-12-05. Paths are relative to each repo (`SR` = ericdahl-dev/ShowRecorder, `SP` =
ericdahl-dev/SoundcheckPlayer). Live pages were fetched with curl on 2026-12-05 (with `?internal=1`). Traffic was
read from the sites' analytics the same day; exact counts are left out of this public copy.

**Status (2026-12-16):** this note was the input to a plan Eric approved on 2026-12-05. Built since: the general guide
and `/virtual-soundcheck/xr18` (#177), `/virtual-soundcheck/x32` (#178), `/virtual-soundcheck/wing` (#179),
`/virtual-soundcheck/iphone` (#180), `/llms-full.txt` (#181), a Guides group in the nav and footer (#182), the
`/support` fixes (#176), and on showrecorder.app links from 16 mixer guides plus llms.txt (ShowRecorder #1358,
#1359) and the Lightning wording (ShowRecorder #1355, #1356). Item 5 became the general guide at `/virtual-soundcheck`; item 6 (exporting Stems from a DAW) is not built. The open
questions at the end were answered then. The MR18 has been run on real hardware since (Eric, 2026-12-20), so the fix suggested around line 200 is out of date.

Eric's request: the site "needs More information sections, like how ShowRecorder has." Later context from Eric,
relayed by the coordinator: the goal is "a slightly larger footprint for SEO and marketing purposes." So this note
leans toward a short list of indexable pages that target search phrases, not a ShowRecorder-sized docs tree.

## 1. Nothing on showrecorder.app is headed "More information"

- No source file in either site holds "More information", "More info", "Learn more" or "Resources" as a heading
  (grep over `app/`, `components/`, `lib/` of both sites; the only hits are source links inside SR mixer guides).
- The live showrecorder.app home page has no such heading either (headings pulled from the live HTML).
- Where showrecorder.app does group its information pages:
  - **The nav** (`SR website/lib/site.ts:148-155`): Features, Guides, Pricing, Docs, Compare, Support. Features and
    Guides open panels (`SR website/components/Header.tsx`):
    - Features panel: "Record" and "Get going" (Setup, FAQ, In the beta) (line 48).
    - Guides panel: "By mixer" (XR18 and MR18, X32 and M32, Supported mixers) (line 82) and "Guides" (Recording
      guides, Pre or post fader, Choosing an app) (line 88).
  - **The footer** (`SR website/components/Footer.tsx`) has four link columns:
    - "Product" (line 28): Features, Pricing, Compare, What's new.
    - "By mixer" (line 53): XR18 and MR18, X32 and M32, Recording guides.
    - "Help" (line 73): Docs, Support, Report a problem, Email.
    - "More" (line 96): SoundcheckPlayer, Facebook, Source on GitHub, Privacy.
  - **The docs sidebar** (`SR website/app/docs/layout.tsx`): every doc page beside the article, titled "Docs".
  - **Home page sections** missing from SP: "What you need" (`SR website/app/page.tsx:357`), pricing, and a 14-question
    FAQ (line 514). SP's home has 6 questions (`SP website/lib/questions.ts`).
- The SP footer (`SP website/components/SiteFooter.tsx`) has two columns. "App" (line 49) holds three links back into
  the home page (#player, #folders, #mixers). "Help" (line 63) holds the guide, Support and Privacy. The SP nav
  (`SP website/components/SiteHeader.tsx`) has App (a panel), Mixers (a home anchor), Guide and Support.

## 2. ShowRecorder's information pages (inventory)

About 50 pages; `SR website/app` totals about 6,500 lines of page source.

| Section | Pages | Covers | Size and structure |
|---|---|---|---|
| Docs `/docs/*` | Overview plus 13 (`SR website/lib/docs.ts`) | Getting started, USB cable, what gets recorded, Mixer Link, auto-gain, USB drive, arming, Markers, Templates, Watch, DAW, pricing, troubleshooting | MDX, 36-110 lines each. The list lives in `lib/docs.ts` (title, description, nav label). The sidebar comes from `app/docs/layout.tsx`. Tests: `tests/docsNav.test.ts`, `tests/seo.test.ts` (description matches the page), `tests/troubleshooting.test.ts`, per-feature copy tests. |
| Recording guides `/guides/record/*` | Hub plus 19 mixer guides plus "Pre or post fader" | Per-mixer USB multitrack: quick start, routing, tap points, playback for virtual soundcheck, Mac/iPad/iPhone, sources | `content.mdx` (109-248 lines) plus a 19-line `page.tsx` on shared parts (`components/GuideParts.tsx`, `GuideJsonLd.tsx`, `lib/guide.ts`, `lib/mixerGuides.ts`, which also holds each guide's FAQs). Tests: `mixerGuidePages`, `mixerGuides`, `guideShell`, `mdxTables`, `tapPointGuide`, `virtualSoundcheckSection`. |
| Other guides | `/guides/best-app-record-digital-mixer-iphone`, `/guides/record-gig-without-laptop` | App comparison; the "you need a laptop" myth | MDX; `bestAppGuide.test.ts`, `guideNoLaptop.test.ts` |
| Mixer product pages `/mixers/xr18`, `/mixers/x32` | 2 | ShowRecorder on that mixer; hero, screenshots, FAQ | `page.tsx` plus `content.mdx`, `components/MixerHero.tsx`, `MixerFaq.tsx`, FAQs in `lib/mixerFaqs.ts`. Tests: `mixerPages`, `x32AppStore`, `mixerTypoRedirect` (nginx). |
| Features, Compare | `/features`, `/compare` | Feature list; ShowRecorder against other apps | TSX from `lib/features.ts`, `lib/compare.ts`; `compare.test.ts`, `comparePicksGrid.test.ts` |
| Pricing | `/docs/pricing` | Free, Trial, Pro, Show-Safe Promise | MDX, price from `lib/price.ts`; `proPrice`, `pricingBuyLine`, `navPricing` tests |
| Support, privacy, changelog | `/support`, `/privacy`, `/changelog` | FAQ and contact; privacy; release notes | MDX/TSX; changelog from `lib/changelog.ts` (`changelog.test.ts`, `versionStamp.test.ts`) |
| AI and crawler files | `/llms.txt`, `/llms-full.txt`, sitemap | A short map, and every guide and FAQ in full | `lib/llms.ts`, `app/llms*.txt/route.ts`; tests `llmsFullGuides`, `llmsFullVirtualSoundcheck`, `llmsProductPages`, `sitemap`, `pageDates` (dates written by `scripts/page-dates.mjs`) |

Site-wide checks on the SR side: `tests/vocab.test.ts` (words to avoid; lowercase "mixer", see section 5),
`tests/seoTitlesLinks.test.ts`, `pageTitles.test.ts`, `metadata.test.ts`, `soundcheckPlayerLink.test.ts`.

## 3. soundcheckplayer.app today

- **Pages:** `/` (324 lines), `/virtual-soundcheck` (174 lines, plus 206 in `lib/virtualSoundcheck.ts`), `/support`
  (FAQ of 11 in `lib/faq.ts`), `/privacy`. The sitemap lists exactly those 4 (`SP website/app/sitemap.ts`; live
  https://soundcheckplayer.app/sitemap.xml, lastmod 2026-12-03/04).
- **llms.txt:** yes, 58 lines live (`SP website/lib/llms.ts`). It has Facts, Questions, Pages, Optional. There is no
  llms-full.txt.
- **Structured data:** SoftwareApplication (`lib/structuredData.ts`), FAQPage on /support, and HowTo plus FAQPage on
  /virtual-soundcheck (`SP website/README.md`, Tests section).
- **Guide headings** (`SP website/app/virtual-soundcheck/page.tsx`): What a virtual soundcheck is, and why; How to do
  one with an XR18 or MR18; Where the multitrack comes from; A laptop with a DAW, or a phone with SoundcheckPlayer;
  Questions; Small print.
- **Traffic, last 30 days** (pageviews by path and referrer): most visits came direct or from Facebook posts, almost
  none from showrecorder.app, and **none** from any search engine or AI assistant.

Content bugs found while reading (small, separate from this plan):

- **`SP website/lib/faq.ts:95`** ("How do I get it?") still says "Leave your email on the home page and you'll get the
  TestFlight invite when the public beta opens." The live /support page and its FAQPage data say the same, though
  `TESTFLIGHT_URL` is set (`SP website/lib/site.ts`). `lib/questions.ts` handles both cases. The FAQ does not.
- The /support formats answer leaves out CAF. `lib/questions.ts:52` and `lib/virtualSoundcheck.ts:89` include it.

## 4. Where ShowRecorder's search traffic actually comes from

Last 60 days, pageviews on showrecorder.app whose referrer is a search engine or AI assistant, landing pages in
order: the home page (brand searches), then `/guides/record/wing` (the most, including Gemini), `/guides/record/m32`,
`/guides/record/yamaha-dm3`, `/mixers/xr18`, then `zoom-l12`, `ui24r` and `/mixers/x32`. Other guides and docs get
a handful each.

So the pages that earn search visits are the **per-mixer, task-specific guides**, ranked mostly by mixer name. Home
gets brand searches. The docs get almost none. Every one of those 19 guides already has a section called "<Mixer>
playback for virtual soundcheck" (e.g. `SR website/app/guides/record/x32/content.mdx:166`, `wing/content.mdx:154`,
`xr18/content.mdx:119`). Those sections send readers to SR's hub section, which links to soundcheckplayer.app
(`SR website/lib/mixerGuides.ts:290-312`). That chain yields almost no visits (section 3).

"Virtual soundcheck" is the target phrase (Eric, 2026-12-03, in `SP docs/app-store/listing.md`, "Decided"). virtualsoundcheck.app already 301s to
`https://soundcheckplayer.app/virtual-soundcheck?utm_source=virtualsoundcheck&utm_campaign=domain` (curl, 2026-12-05).

## 5. What the app can back (true today, beta-only, not built)

| Claim | Status | Source |
|---|---|---|
| Plays a ShowRecorder Take (with Markers) or a Folder of Stems over USB, one Stem per channel | True today | `SP docs/app-store/listing.md`, "Where each claim comes from" |
| Formats WAV, AIFF, CAF, Apple Lossless, AAC, FLAC, MP3; 44.1-96 kHz (MP3 at 44.1/48); converted as it plays | True today | `SP website/lib/virtualSoundcheck.ts:89`, `StemFolderScan.audioExtensions` |
| Switches XR18/MR18 inputs to USB, asks first, Restore | True today (X Air driver) | `SP website/lib/faq.ts` "x-air", "restore" |
| Run on real hardware | **XR18 from an iPhone and from a Mac only**. MR18 and iPad not run. | `SP website/lib/faq.ts` (rules comment), Eric 2026-12-03 |
| X32/M32 switching, in blocks of 8 | **Beta only** (Debug + TestFlight), never run on a real desk | `SP Packages/SoundcheckKit/Sources/MixerSwitch/X32SwitchAvailability.swift:27`; issue #104 |
| WING switching | **Not built** (issue #174, opened 2026-12-04) | `gh issue list` |
| Any other mixer: hand-set list of USB returns, no switching | True today | `SP website/lib/faq.ts` "hand-set"; `MixerSwitch/HandSetReturns.swift` |
| Preview on the phone speaker | True today | `SP website/lib/faq.ts` "preview" |
| No playback while ShowRecorder records; Shows appear by themselves | Not built (#7, #132) | listing.md "Kept out of the copy" |
| One-tap "Play in SoundcheckPlayer" from ShowRecorder | Not built (#175) | `gh issue list` |
| Price, App Store | None decided (#26); in TestFlight | `SP website/lib/site.ts`, `lib/llms.ts` rules |

## 6. Reuse, checks and constraints

**Copy, don't share.** The two sites are separate Next.js projects in separate repos (`SP website/README.md`: "its
own project"). ShowKit shares Swift code only, not web code. SP already copies SR's patterns: the taste kit, the
`?internal=1` guard, pageDates, llms.txt, chat. The pieces worth copying for new pages:

- SR's guide pattern: a data file holds the words and FAQs (`lib/mixerGuides.ts`); a thin page; JSON-LD built from the
  same strings (`components/GuideJsonLd.tsx`); a test per page that checks facts and structured data.
- SP's own `/virtual-soundcheck` already does this (`lib/virtualSoundcheck.ts` plus `components/GuideStep.tsx`), so
  new SP pages should follow it, not SR's MDX.

**Checks that apply on the SP side:**

- The org's "spelling" check (American spelling) runs on SP pull requests too (PR #170's checks include `spelling`).
- `tests/site.test.ts`: every page in `lib/pageDates.ts` with sources and fingerprint, and the sitemap lists every
  page. A new page must be added to `app/sitemap.ts` and `PAGE_DATES`.
- `tests/llms.test.ts`: ASCII only, tagged showrecorder.app links. New pages go in llms.txt's "Pages".
- `tests/page.test.tsx` and `virtualSoundcheck.test.tsx`: no em dashes or exclamation points, no Cambridge-MT Stem
  names, "virtual soundcheck" always lowercase, tagged showrecorder.app links. New pages need the same tests.
- `tests/metadata.test.ts`: title and description lengths, canonical address.
- There is no vocab script on SP. **Watch the casing:** SP's glossary capitalizes Mixer, Stem, Take
  (`SP GLOSSARY.md`; `lib/virtualSoundcheck.ts` rules), while SR's `tests/vocab.test.ts:17` fails on a capitalized
  "Mixer" outside "Mixer Link". Text moved between the sites must be re-cased.

**Constraints:**

- Visual changes go to Eric as a preview first (the coordinator's brief; compare SR #1346, "waits for Eric's OK").
- The `?internal=1` guard is in both sites (`SP website/lib/analytics.ts:44-57`, `SR website/lib/analytics.ts:82-96`).
  Keep it when adding pages, and use it when checking pages by hand.
- Every link to the other site is tagged. SP uses `showRecorderLink(path, campaign)` with a `Campaign` union
  (`SP website/lib/site.ts`). New pages need new campaign values. SR uses `soundcheckPlayerLink(campaign)`
  (`SR website/lib/site.ts:24`).
- "virtual soundcheck" is a lowercase description, never the name (Yamaha reg. 3535630; `SP CLAUDE.md`). Each page
  that leans on the phrase carries the not-affiliated note.
- Test stems: only the "Saturday Show" fixture in screenshots, never Cambridge-MT (`SP website/README.md`,
  Screenshots).

## (a) What "More information sections" most likely means

**More pages of information that a search engine can find, reached from nav and footer groups like ShowRecorder's.
Not a single home-page block.** Evidence:

1. There is no literal "More information" on showrecorder.app (section 1). The closest things are its "Guides" and
   "Docs" nav items and its footer columns, all of which lead to separate pages. SP's footer and "App" menu point back
   into its own home page (`SiteFooter.tsx:49-62`, `SiteHeader.tsx`).
2. Eric's follow-up says the aim is "a slightly larger footprint for SEO and marketing".
3. ShowRecorder's search visits land on per-mixer guides, not on its docs (section 4). SP has one guide and no search
   visits at all (section 3).

Less likely reading: a few more home-page sections like SR's "What you need" and a longer FAQ. These are cheap and can
ride along with item 7 below, but they add no indexable pages.

## (b) Proposed pages, prioritized

Each page: a target phrase, substance the app can back, HowTo and/or FAQPage data built from the page's own strings,
an entry in the sitemap, `PAGE_DATES` and llms.txt "Pages", and tagged links to and from the matching SR guide.

| # | Page | Target phrase | Why it should rank or get cited | Status |
|---|---|---|---|---|
| 1 | Cross-links from SR's 19 "playback for virtual soundcheck" sections, plus SR's footer, hub and llms files, straight to the matching SP page (tagged `utm_source=showrecorder&utm_campaign=guide-<mixer>`) | (supports all) | Those guides are where SR's Google, Gemini and ChatGPT visits land (WING, M32 and DM3 most). Today they reach SP through one hub hop, with almost no visits. A link from a page that already ranks for "<mixer> playback" is the fastest gain. | **Can write today** (an SR PR; words limited to what SP's site says, per `SR website/lib/mixerGuides.ts:290-312`) |
| 2 | `/virtual-soundcheck/xr18` ("XR18 and MR18 virtual soundcheck from an iPhone") | xr18 virtual soundcheck, mr18 virtual soundcheck, xr18 usb playback | This is the one mixer the app switches and has been run on (XR18, iPhone and Mac). It pairs with SR's `/mixers/xr18` and `/guides/record/xr18`, which already rank. The routing facts already exist in SR's XR18 guide (line 119). Option: keep the XR18 steps on `/virtual-soundcheck` and make this a deeper page. Or make `/virtual-soundcheck` the general guide and move the XR18 steps here (question 2). | **Can write today**. The MR18 must stay "supported, not run on real hardware". |
| 3 | `/virtual-soundcheck/x32` ("X32 and M32 virtual soundcheck") | x32 virtual soundcheck, m32 virtual soundcheck, x32 usb card playback | Second-largest mixer family on SR's site. The M32 guide is SR's #2 search page. The mixer-side steps are documented in SR's X32/M32 guides (`x32/content.mdx:166-180`). | **Can write today, hand-set only**. Switching is beta-only and never run on a real desk. The page can describe the hand-set list today and mention the beta with that caveat. Needs Eric's call (question 3). |
| 4 | `/virtual-soundcheck/wing` | behringer wing virtual soundcheck, wing usb playback | `/guides/record/wing` is SR's top search page (Google and Gemini), so the demand is proven. | **Hand-set list only, nothing tested** (switching is #174). Needs Eric's OK to publish a page where the app only shows a list. **Blocked on feature** if the page is to promise switching. |
| 5 | `/guides/play-multitrack-through-mixer` (any mixer: USB returns, the hand-set list, with a table that links SR's 19 per-mixer playback sections) | play back multitrack through mixer, usb returns virtual soundcheck, soundcheck without the band | Catches the generic, non-brand queries and answers "does it work with my mixer?" honestly (hand-set list). AI assistants cite tables of per-model facts, and SR's llms-full already carries those facts. | **Can write today**. Claim no test on any mixer but the XR18. |
| 6 | `/guides/export-stems-from-daw` (Reaper, Logic, Pro Tools and others: one file per channel, numbered names like "01 Kick", formats) | export stems for virtual soundcheck, reaper virtual soundcheck | The Folder of Stems is half the app (#23). The numbering rule and formats come from the code (`ChannelRules.swift`, `StemFolderScan`). It also targets engineers who don't use ShowRecorder. | **Needs research**: each DAW's menu path from its maker's docs, cited as SR's guides do. App-side facts can be written today. |
| 7 | `/virtual-soundcheck-iphone` or a "without a laptop" page | virtual soundcheck iphone, virtual soundcheck without laptop, virtual soundcheck ipad | Mirrors SR's `/guides/record-gig-without-laptop`, which gets Google visits for the "you need a laptop" myth. Expands the existing laptop-versus-phone table. | **Can write today** (iPhone and Mac tested; the iPad named but "not run on real hardware") |
| 8 | Footprint plumbing: an "Info"/"Guides" footer column and nav panel listing pages 2-7; `llms-full.txt` (as SR has); HowTo/FAQPage per page; sitemap and pageDates; fixes to `/support` (TestFlight answer, CAF) | (all) | Lets crawlers and assistants find every page from every page. llms-full gives AI search the whole site on one page, as SR's does. | **Can write today**. The nav/footer change is visual, so it goes to Eric as a preview first. |

Not proposed now: a docs tree, pricing, compare and changelog pages. Pricing is undecided (#26). There are no
competitors researched for SP. A changelog for a TestFlight beta adds little search value. Revisit at App Store launch.

Suggested order: 1 and 8 (no new claims, the fastest gain), then 2, 5, 3, 7, then 4 and 6. Ship each page as its own
small PR.

## showrecorder.app: top improvements noticed along the way

This is not a full audit. These five came up while reading for this note. Paths are in `SR website/`.

1. **The Lightning claim is stronger than the evidence.** `app/guides/record-gig-without-laptop/page.mdx:50` says
   "An iPhone 14 or earlier can't take the mixer's channels". Nothing in the repo backs that: it is untested, not
   proven impossible. The docs say only "A USB-C iPhone (iPhone 15 or later)" (`app/docs/getting-started/page.mdx:17`,
   `app/docs/usb-cable-and-setup/page.mdx:11`).
   Fix: "Lightning iPhones (iPhone 14 or earlier) haven't been tested. ShowRecorder is built for a USB-C iPhone (15 or
   later) or a USB-C iPad."
2. **It overclaims SoundcheckPlayer's testing.** `lib/mixerFaqs.ts:29` says SoundcheckPlayer "has been run on a real
   XR18 and a real MR18". SP's own pages say the MR18 has not been run (`SP website/lib/faq.ts`, "tested"), and the
   entry's comment (line 26) promises "nothing called tested".
   Fix: "It has been run on a real XR18, from an iPhone and from a Mac. The MR18 has not been run on real hardware yet."
3. **The pages that rank send almost nothing to SoundcheckPlayer.** The 19 "<Mixer> playback for virtual
   soundcheck" sections (for example `app/guides/record/wing/content.mdx:154`) link only to the hub section. The WING,
   M32 and DM3 guides are SR's top search pages, yet SR sent almost nothing (sections 3-4).
   Fix: add one tagged line per playback section that links to the matching soundcheckplayer.app page (plan item 1).
4. **llms.txt links only SoundcheckPlayer's home page.** The live https://showrecorder.app/llms.txt (line 79) has no
   link to https://soundcheckplayer.app/virtual-soundcheck, which is the page for the phrase.
   Fix: add the guide as a second tagged line in `lib/llms.ts` (near line 149) and in llms-full's virtual soundcheck
   section.
5. **The changelog title has no search words.** `lib/metadata.ts:43` gives "What's new in ShowRecorder" (also noted in
   an earlier SEO pass, 2026-11-05).
   Fix: "ShowRecorder release notes: what's new for iPhone and iPad". This is low priority.

## (c) Open questions for Eric

1. **What did you mean by "More information sections"?**
   a) New pages (guides per mixer, etc.) with a Guides/Info group in the nav and footer, like ShowRecorder's.
   b) More sections on the home page (What you need, a longer FAQ).
   c) Both.
2. **Where should the XR18 steps live?**
   a) Keep them on `/virtual-soundcheck` and add the mixer pages beside it.
   b) Make `/virtual-soundcheck` a general guide and move the XR18 steps to `/virtual-soundcheck/xr18`.
3. **X32/M32 page while switching is beta-only and not run on a real desk:**
   a) Publish now: the hand-set list, with "in the beta, not yet run on a real desk" for switching.
   b) Publish with the hand-set list only, and no word about switching.
   c) Wait until you have run it on a real X32 or M32.
4. **WING page (your top search page on ShowRecorder, no switching yet):**
   a) Publish now with the hand-set list only.
   b) Wait for #174.
   c) Skip WING for now.
5. **Other mixers:** one general "play through any mixer" page (item 5), or separate pages for the mixers that rank on
   ShowRecorder (M32, DM3, Ui24R, L-12)?
   a) One general page.
   b) Separate pages for the top 3-4.
   c) The general page now, separate pages later if it gets visits.
6. **ShowRecorder's 19 playback sections:** may each link straight to the matching SoundcheckPlayer page (tagged)?
   a) Yes, all of them.
   b) Only XR18 and X32/M32, where the app switches.
   c) Keep the single link from the hub.
7. **Hardware:** has anything been run since 2026-12-03, such as an MR18, an iPad or a real X32/M32? Each one changes
   what the pages may say.
   a) No change.
   b) Yes (which?).
