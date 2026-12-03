# soundcheckplayer.app

The landing page for SoundcheckPlayer: one static Next.js page (App Router, TypeScript, Tailwind CSS 4) exported to
plain HTML and served by nginx. It is set up the same way as showrecorder.app (ShowRecorder's `website/`), trimmed to
one page. It lives in this repo beside the app, but it is its own project, and nothing in the Xcode project reads it.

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
- `tests/site.test.ts` checks the tagged showrecorder.app links and where "Get the beta" goes.
- `tests/metadata.test.ts` checks the title and description lengths, the canonical address, and that the share
  image is a 1200 x 630 PNG on the Open Graph card and a large Twitter card.
- `tests/layout.test.tsx` checks that the width, header, type scale and hero order are showrecorder.app's (#100), so
  the two sites' headers and titles line up.
- `tests/analytics.test.ts` checks the PostHog setup, the `?internal=1` opt-out and the Content-Security-Policy.
- `tests/structuredData.test.tsx` checks the SoftwareApplication data restates the page and states no price, offer,
  rating, review or download link.

## Where things live

| What | Where |
| --- | --- |
| The page | `app/page.tsx` |
| The Questions block (each answer restates the page; also in `/llms.txt`) | `lib/questions.ts`, `tests/questions.test.tsx` |
| The 404 page (exported as `404.html`; nginx serves it with a 404 status) | `app/not-found.tsx` |
| Title, description, theme color | `app/layout.tsx` |
| Share image (1200 x 630) and its alt text | `public/og-image.png`, `lib/metadata.ts` |
| Styles and tokens (Dark first, light when the system is light) | `app/globals.css` |
| `/llms.txt`, the facts for AI assistants (only what the page says) | `lib/llms.ts`, `app/llms.txt/route.ts`, `tests/llms.test.ts` |
| Site URL, TestFlight link, tagged showrecorder.app links | `lib/site.ts` |
| Beta sign-up (Buttondown) | `lib/signup.ts`, `components/BetaSignup.tsx` |
| Visit counts (PostHog) | `lib/analytics.ts` |
| Screenshots and alt text | `lib/screenshots.ts`, `public/images/` |
| Favicon and Apple touch icon | `app/icon.png`, `app/apple-icon.png` (from the app icon) |
| Structured data for search engines (SoftwareApplication, no price or rating) | `lib/structuredData.ts` |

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
magick docs/screenshots/67/b-playing-into-mixer-iphone-dark.png -strip -quality 82 website/public/images/player-dark.jpg
```

### Analytics and the sign-up

- PostHog project "Owned Sites", the same public project key and cookieless setup as showrecorder.app. Filter by
  `$host = soundcheckplayer.app`. Events: pageviews, `join_beta_clicked` (with `destination`: `signup` or
  `testflight`) and `signup_submit`. Open the site once with `?internal=1` to stop counting your own visits.
- The sign-up posts to Buttondown's embed endpoint for the "ericdahl.dev" newsletter, like showrecorder.app's
  release news form, with metadata `interest=soundcheckplayer`.

## Deploy (Coolify): a todo for Eric

Nothing has been created or pointed yet. Set up a Coolify app the same way as showrecorder.app:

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
`https://soundcheckplayer.app`, serves `404.html` for unknown paths, caches `/_next/static/` for a year and everything
else for 5 minutes, and sends HSTS, CSP, nosniff, Referrer-Policy and X-Frame-Options on every response. Other hosts,
such as pull-request previews, get `X-Robots-Tag: noindex`.

Also for Eric:

- Choose a support address or page for SoundcheckPlayer. The footer's Support link goes to showrecorder.app/support
  for now (`TODO(Eric)` in `app/page.tsx`).
- virtualsoundcheck.app is out of scope; redirect it later if you want.
