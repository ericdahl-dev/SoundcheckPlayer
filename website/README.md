# soundcheckplayer.app

The site for SoundcheckPlayer: a static Next.js site (App Router, TypeScript, Tailwind CSS 4) exported to plain HTML
and served by nginx. It is set up the same way as showrecorder.app (ShowRecorder's `website/`), trimmed to the
landing page, `/privacy`, `/support` and the `/virtual-soundcheck` guide. It lives in this repo beside the app, but it is its own project, and nothing in the Xcode project reads it.

## Requirements

- Node 22 (`.nvmrc`; anything from 20.9 works)
- Corepack, which supplies Yarn 4.12.0 from the `packageManager` field: run `corepack enable` once

## Build, test, preview

```sh
cd website
yarn install --immutable
yarn test:run     # vitest, once (`yarn test` watches)
yarn lint         # eslint with eslint-config-next
yarn build        # writes the site to out/
yarn start        # serves out/ (without the nginx rules)
```

To check exactly what production serves:

```sh
docker build -t soundcheckplayer-site website/
docker run --rm -p 8350:80 soundcheckplayer-site   # http://localhost:8350
```

CI (`.github/workflows/ci.yml`, job "Website") runs lint, tests, the build and the Docker image when `website/`
changes.

## Tests

- `tests/page.test.tsx` renders the page and checks what it says: the formats, X Air switching and Restore, the
  hand-set list, preview, Takes with Markers and a Folder of Stems; no pricing and no App Store link; "Get the beta"
  and the Buttondown form tagged `soundcheckplayer`; every showrecorder.app link tagged; privacy and support in the
  footer; no exclamation points, em dashes or Cambridge-MT Stem names; and only the checked screenshots.
- `tests/site.test.tsx` checks the tagged showrecorder.app links, where "Get the beta" goes, the one support contact,
  that every page and llms.txt read the formats from the one list (`AUDIO_FORMATS` in `lib/site.ts`),
  that the sitemap lists every page, and that each page's last-edit date is real, not in the future and not stale:
  the test fails when a page's sources changed since its date was set (`lib/pageDates.ts`).
- `tests/metadata.test.ts` checks the title and description lengths (every page's title 60 characters or fewer: `pageTitle` in
  `lib/pageMetadata.ts` drops " - SoundcheckPlayer" when it would not fit), the canonical address, and that the share
  image is a 1200 x 630 PNG on the Open Graph card and a large Twitter card.
- `tests/privacy.test.tsx` renders `/privacy` and checks the effective date, the app part (nothing collected, no
  internet, the local network for the Mixer, `SoundcheckPlayer.json`) kept apart from the website part (PostHog,
  Buttondown), that the home page's privacy section uses the same words and links to it, and that it makes no
  claims nobody checked: no price, no law it "complies" with, no ratings.
- `tests/support.test.tsx` renders `/support` and checks each FAQ entry, that only the XR18 from an iPhone
  and a Mac, and the MR18, are called tested (not the iPad), and that a sentence naming the MR18 does not name an iPhone, iPad or Mac after it, that the contact comes from `SUPPORT_CONTACT_URL`, and that the questions are marked up as FAQPage structured data, word for word what the page shows.
- `tests/layout.test.tsx` checks that the width, header, type scale and hero order are showrecorder.app's (#100), so
  the two sites' headers and titles line up.
- `tests/guideChecks.tsx` holds the checks every guide by Mixer shares (HowTo and FAQPage data word for word, tagged
  links, sources, the trademark notes, nothing called tested but the XR18 from an iPhone and a Mac and the MR18 (never tied to a device: the check catches a device named after the MR18, or the MR18 beside the XR18), sitemap, page date
  and llms.txt); `tests/xr18Guide.test.tsx` and the other guide tests call it, then check their own facts.
- `tests/virtualSoundcheck.test.tsx` renders `/virtual-soundcheck` and checks that its HowTo and FAQPage structured
  data say exactly what the page says, the trademark note, the tagged showrecorder.app links, the canonical address and
  that "virtual soundcheck" is always lowercase.
- `tests/chat.test.ts` checks the support chat: the SDK loads only on a click and only once, the email fallback, the
  bubble on every page but `/support`, no resource hints to the chat host, and the chat host in the CSP.
- `tests/robots.test.ts` checks that robots.txt allows every crawler, names the AI crawlers (`AI_CRAWLERS` in
  `lib/site.ts`) and blocks nothing.
- `tests/analytics.test.ts` checks the PostHog setup, the `?internal=1` opt-out and the Content-Security-Policy.
- `tests/structuredData.test.tsx` checks the SoftwareApplication data restates the page and states no price, offer,
  rating, review or download link, the WebSite data's name, and that the home page's FAQPage is word for word its Questions.

## Where things live

| What | Where |
| --- | --- |
| The landing page | `app/page.tsx` |
| `/privacy`: the app, then this website. The words shared with the home page, and the effective date | `app/privacy/page.tsx`, `lib/privacy.ts` |
| `/support`: the FAQ and the contact | `app/support/page.tsx`, `lib/faq.ts` |
| `/virtual-soundcheck`: the guide for any Mixer. The steps, the guides by Mixer (`GUIDES_BY_MIXER`), the comparison, the FAQ and their structured data, with a source for each fact. A step shows a screenshot under its words when it has a `shot` | `app/virtual-soundcheck/page.tsx`, `lib/virtualSoundcheck.ts`, `components/GuideStep.tsx` |
| The guide to exporting Stems from a DAW (`/virtual-soundcheck/export-stems-from-daw`): a guide in the same form, with the app's rules read from the Swift code and each DAW's steps from its maker's documentation, read with the dialog images (Reaper's Consolidate/Export Tracks first, Logic Pro's All Tracks as Audio Files, Pro Tools' Track > Bounce; the version is on the page and in its sources, and a line of ours is marked "Our advice"). It says once, in our own voice, that we haven't tried these exports with the app. It sits under `/virtual-soundcheck`, not `/guides`, because `GuidePage`, the breadcrumbs and `tests/guidesNav.test.tsx` assume that parent. `tests/exportStemsGuide.test.tsx` checks its file list against `StemFolderScan`, its quotes against the app and its option names | `lib/guides/exportStems.ts`, `app/virtual-soundcheck/export-stems-from-daw/page.tsx` |
| The guides by Mixer (`/virtual-soundcheck/xr18`, ...): one data file each, drawn by one component, with HowTo and FAQPage data from the same strings. Links in their text are written `[words](href)`. Add a guide: its data file, a thin `page.tsx`, a `Campaign`, the sitemap, `PAGE_DATES`, llms.txt's Pages, `GUIDES_BY_MIXER` and a test that calls `describeGuide` (`tests/guideChecks.tsx`) | `lib/guides/*.ts`, `lib/guide.ts`, `components/GuidePage.tsx`, `app/virtual-soundcheck/*/page.tsx` |
| The support contact, one constant (`SUPPORT_CONTACT_URL`, a mailto: for `CONTACT_EMAIL`) | `lib/site.ts` |
| Support chat (Chatwoot at chatwoot.ericdahl.dev, inbox "SoundcheckPlayer Website"), loaded only when pressed | `lib/chat.ts`, `components/ChatBubble.tsx`, `components/ChatButton.tsx` |
| Header and footer on every page. The header's Guides panel and the footer's Guides column list every guide page from one list (`GUIDE_PAGES`; `tests/guidesNav.test.tsx` checks it matches the sitemap) | `components/SiteHeader.tsx`, `components/SiteFooter.tsx`, `lib/guideLinks.ts` |
| A page's title, description and canonical address | `lib/pageMetadata.ts` |
| The sitemap: add each new page here | `app/sitemap.ts` |
| Each page's last-edit date (the sitemap's `lastmod`), its sources and their fingerprint. When a page changes, the test prints the new fingerprint: set it and the date | `lib/pageDates.ts` |
| The Questions block (each answer restates the page; also in `/llms.txt`) | `lib/questions.ts`, `tests/questions.test.tsx` |
| The 404 page (exported as `404.html`; nginx serves it with a 404 status) | `app/not-found.tsx` |
| Title, description, theme color | `app/layout.tsx` |
| Share image (1200 x 630) and its alt text. `sh website/scripts/og-image.sh` makes it from `scripts/og-image/template.html` | `public/og-image-vsc.png`, `lib/metadata.ts` |
| Styles and tokens (Dark first, light when the system is light) | `app/globals.css` |
| `/llms.txt`, the facts for AI assistants (only what the page says), and `/llms-full.txt`, the facts, the questions and every guide on one page (the guides' steps, questions and sources, built from their data files) | `lib/llms.ts`, `app/llms.txt/route.ts`, `app/llms-full.txt/route.ts`, `tests/llms.test.ts`, `tests/llmsFull.test.ts` |
| Site URL, TestFlight link, tagged showrecorder.app links | `lib/site.ts` |
| Beta sign-up (Buttondown) | `lib/signup.ts`, `components/BetaSignup.tsx` |
| Visit counts (PostHog) | `lib/analytics.ts` |
| Screenshots and alt text | `lib/screenshots.ts`, `public/images/` |
| Favicon and Apple touch icon | `app/icon.png`, `app/apple-icon.png` (from the app icon) |
| Structured data for search engines: SoftwareApplication (no price or rating), WebSite (the site name, also "Soundcheck Player") and the home page's FAQPage; the guides' BreadcrumbList is in `lib/guide.ts` | `lib/structuredData.ts` |

### The TestFlight link

`TESTFLIGHT_URL` in `lib/site.ts` is `null` until SoundcheckPlayer goes to External testers. While it is null, "Get
the beta" scrolls to the email sign-up. Set it to the public link and the buttons go to TestFlight, and the sign-up
section shows a "Join on TestFlight" button above the form.

### Screenshots

Only shots of the fixture Takes ("Saturday Show": Kick, Snare, OH and so on) from `docs/screenshots/67`. Never a shot
of the Cambridge-MT test Stems ("Scarlett": Drums, Percussion, Maracas, Cabasa, Elec Piano Pad), which can't ship.
That rules out all of `docs/screenshots/67-band`. `lib/screenshots.ts` lists which file each image came from. To
regenerate one:

```sh
magick docs/screenshots/67/g-take-list-mini-player-iphone-dark.png -strip -quality 82 website/public/images/takes-dark.jpg
```

The hero's iPad and iPhone come from the raw App Store frames in `docs/app-store/screenshots` (the iPad's frame 3,
jump to song, and the iPhone's frame 2, the Take list), in Dark, with no debug text. `scripts/hero-images.sh` makes
both at the sizes the page expects:

```sh
sh website/scripts/hero-images.sh
```

### The share image

`public/og-image-vsc.png` (1200 x 630) is the picture a pasted link shows in Facebook, iMessage and Slack: the app
icon, the name and the subtitle on the Dark background. Edit `scripts/og-image/template.html`, then make it again with
headless Chromium and ImageMagick (and the Liberation Sans font):

```sh
sh website/scripts/og-image.sh
```

Facebook caches an image by its URL. When the picture changes, give it a new file name (`OUT` in the script), point
`OG_IMAGE.url` in `lib/metadata.ts` at it and delete the old file.

### Analytics and the sign-up

- PostHog project "Owned Sites", the same public project key and cookieless setup as showrecorder.app. Filter by
  `$host = soundcheckplayer.app`. Events: pageviews, `join_beta_clicked` (with `destination`: `signup` or
  `testflight`) and `signup_submit`. Open the site once with `?internal=1` to stop counting your own visits.
- The sign-up posts to Buttondown's embed endpoint for the "ericdahl.dev" newsletter, like showrecorder.app's
  release news form, with metadata `interest=soundcheckplayer`.

## Deploy (Coolify)

The site is live at https://soundcheckplayer.app (since 2026-12-02). A merge to `main` deploys by itself, about a minute
later (since 2026-12-03). The Coolify app is set up the same way as showrecorder.app:

| Coolify setting | Value |
| --- | --- |
| Source | GitHub, `ericdahl-dev/SoundcheckPlayer`, branch `main` |
| Build pack | Dockerfile |
| Base directory | `/website` |
| Dockerfile location | `/website/Dockerfile` |
| Exposed port | `80` |
| Domains | `https://soundcheckplayer.app`, `https://www.soundcheckplayer.app` |
| Watch paths (optional) | `website/**`, so app-only commits don't redeploy the site |

DNS for soundcheckplayer.app, at its registrar:

| Type | Name | Value |
| --- | --- | --- |
| A | `@` | the Coolify server's IP, the same one showrecorder.app's A record points at |
| CNAME | `www` | `soundcheckplayer.app` |

Coolify's proxy gets the TLS certificates once DNS points at it. nginx then redirects `www` to
`https://soundcheckplayer.app`, redirects a page asked for with `.html` or a trailing slash (`/support.html`, `/support/`)
to its clean address, serves `404.html` for unknown paths, caches `/_next/static/` for a year and everything
else for 5 minutes, and sends HSTS, CSP, nosniff, Referrer-Policy and X-Frame-Options on every response. Other hosts,
such as pull-request previews, get `X-Robots-Tag: noindex`.

Also for Eric:

- virtualsoundcheck.app is out of scope; redirect it later if you want.

### IndexNow

After each deploy the site tells [IndexNow](https://www.indexnow.org) (Bing, and the search engines that share it)
which pages changed, so they are crawled again within days rather than weeks.

- The key is `public/858e0ded226fe6208f5df02ca295c083.txt`, served at
  `https://soundcheckplayer.app/858e0ded226fe6208f5df02ca295c083.txt` and holding just the key. It proves the site is
  ours, and it is public by design: no secret is involved. `tests/indexNow.test.ts` checks there is exactly one, and
  CI's Docker step that nginx serves it.
- `.github/workflows/indexnow.yml` runs on every push to `main` that touches `website/`. `scripts/indexnow.mjs`
  compares each page's `lastModified` in `lib/pageDates.ts` at the push's before commit with the pushed one: the
  routes whose date moved (and new routes) are what it sends. If none moved (a fingerprint-only change, styles,
  tests), it sends nothing and stops at once. Otherwise it waits up to 15 minutes until the live sitemap shows each
  of those routes at its new date and the key file is served, then POSTs exactly those pages to
  `https://api.indexnow.org/indexnow`. If they aren't live by then, the run fails and sends nothing. Each run waits
  for its own dates, so two merges close together each send their own pages.
- A push whose before commit isn't in the clone (a new branch, all zeros) sends every page instead.
- Running the workflow by hand (Actions, IndexNow, Run workflow) sends every page in the sitemap.
- An edit that keeps a page's `lastModified` (a second edit on the same day) is not sent.
- The IndexNow run is not part of CI. A red IndexNow run on `main` (a slow deploy, IndexNow down) means only that
  search engines weren't told this time; it does not block a release tag.

Try it without sending anything (`--dry-run` looks once and waits for nothing):

```sh
cd website
node scripts/indexnow.mjs --before HEAD~5 --dry-run   # the pages whose date moved in the last five commits
node scripts/indexnow.mjs --before HEAD --dry-run     # nothing moved: sends nothing
node scripts/indexnow.mjs --all --dry-run             # every page
```

To change the key, replace the file in `public/` (a new 32-character hex name holding the same text, e.g. from
`openssl rand -hex 16`) and update this section.

### Privacy and support pages

`/privacy` and `/support` are the app's privacy policy and support addresses for the App Store, so they say only what
was checked.

- The app part of `/privacy` was checked against the app's code on 2026-12-03 (v0.11.0). When the app changes what it
  sends, stores or asks permission for, change the page and `PRIVACY_EFFECTIVE` in `lib/privacy.ts` with it.
- The website part shares its words with the home page's privacy section (`SITE_VISITS`, `SITE_BETA_LIST`,
  `SITE_CHAT`). Change `lib/analytics.ts`, the sign-up or `lib/chat.ts` and those words together.
- The FAQ (`lib/faq.ts`) is plain data, so it can be marked up as structured data. It calls tested only the XR18,
  from an iPhone and a Mac (Eric, 2026-12-03), and an MR18 (Eric, 2026-12-20; which device played into it is unknown, so
  no sentence ties them; the iPad is not tested), names no other mixer, and gives no price.
- nginx serves `out/privacy.html` at `/privacy` (`try_files $uri $uri.html`); CI's Docker step asks for both pages.
