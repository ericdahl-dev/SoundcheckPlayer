import type { Metadata, Viewport } from "next";
import Script from "next/script";
import { ChatBubble } from "@/components/ChatBubble";
import { posthogInitScript } from "@/lib/analytics";
import { OG_IMAGE } from "@/lib/metadata";
import { SITE_DESCRIPTION, SITE_NAME, SITE_URL } from "@/lib/site";
import "./globals.css";

// "virtual soundcheck" is what people search for. It describes what the app does and is never its name (Yamaha's US
// trademark): keep it lowercase, after the name.
const TITLE = `${SITE_NAME}: virtual soundcheck on iPhone, iPad and Mac`;

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: TITLE,
  description: SITE_DESCRIPTION,
  applicationName: SITE_NAME,
  alternates: { canonical: "/" },
  openGraph: {
    siteName: SITE_NAME,
    type: "website",
    locale: "en_US",
    url: "/",
    title: TITLE,
    description: SITE_DESCRIPTION,
    images: [OG_IMAGE],
  },
  twitter: {
    card: "summary_large_image",
    title: TITLE,
    description: SITE_DESCRIPTION,
    images: [{ url: OG_IMAGE.url, alt: OG_IMAGE.alt }],
  },
  // The taste kit's page declaration (its checker reads these): a software page.
  other: { "site-kind": "software", "page-type": "software" },
};

// The page ground: the app's own near-black, the color it plays on in Dark.
export const viewport: Viewport = {
  themeColor: "#0e1013",
  colorScheme: "dark",
};

// The design system is the taste kit's (public/assets, copied unchanged from the skill): its tokens, grid, buttons,
// nav, cards and the motion layer. Its files load as plain files. The palette below is the app's own colors (the
// icon's green on the app's near-black), set through the kit's `start.mjs brand`. Instrument Sans is served from this
// site (public/fonts), so no font request goes to another company.
export const KIT_CSS = [
  "/assets/system.css",
  "/assets/ui/cards.css",
  "/assets/motion/motion.css",
  "/assets/backgrounds/backgrounds.css",
  "/assets/layout/layout.css",
  "/assets/icons/icon.css",
];

const PALETTE = `
@font-face { font-family: "Instrument Sans"; font-style: normal; font-weight: 400 700; font-stretch: 75% 100%; font-display: swap;
  src: url("/fonts/instrument-sans-latin.woff2") format("woff2"); }
:root {
  --p-bg: #0e1013; --p-surface: #171a20; --p-ink: #f2f4f6; --p-muted: #a9adb6;
  --p-accent: #30d158; --p-accent-ink: #0e1013; --p-action: #30d158; --p-action-ink: #0e1013;
  --p-inv-bg: #f2f4f6; --p-inv-surface: #e0e2e4; --p-inv-ink: #0e1013; --p-inv-muted: #5a5c5f;
  --p-inv-accent: #0e1013; --p-inv-accent-ink: #f2f4f6; --p-inv-action: #0e1013; --p-inv-action-ink: #f2f4f6;
  --font-display: "Instrument Sans", system-ui, sans-serif;
  --font-text: "Instrument Sans", system-ui, sans-serif;
  --font-mono: ui-monospace, "SFMono-Regular", Menlo, Consolas, monospace;
  --display-weight: 500;
  --display-tracking: -0.028em;
  --display-tracking-xl: -0.036em;
  --display-stretch: 96%;
  --ly-scale: 1.04;
}`;

// The hero's entrance and the moments' guard, before the first paint (the kit's motion.md and moments.md).
const ENTER =
  "document.documentElement.classList.add('m-enter','mo-js');setTimeout(()=>document.documentElement.classList.add('m-enter-done'),700);setTimeout(()=>document.documentElement.classList.add('mo-safe'),2500)";

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en" data-type="software" data-radius="soft" data-ground="sage" data-buttons="arrow" data-motion="" suppressHydrationWarning>
      <head>
        <link rel="preload" href="/fonts/instrument-sans-latin.woff2" as="font" type="font/woff2" crossOrigin="" />
        {KIT_CSS.map((href) => (
          <link key={href} rel="stylesheet" href={href} />
        ))}
        <style dangerouslySetInnerHTML={{ __html: PALETTE }} />
        <script dangerouslySetInnerHTML={{ __html: ENTER }} />
      </head>
      <body suppressHydrationWarning>
        {children}
        {/* Click-to-load support chat on every page; nothing loads from the chat server until it is pressed. */}
        <ChatBubble />
        {/* The kit's scripts: the nav's phone sheet, the hero's entrance, hover and press, the hero collage's loop
            and the dealt moment. */}
        {/* After React has hydrated the page, so the kit's changes to the DOM never meet React's. */}
        <Script type="module" src="/assets/system.js" strategy="afterInteractive" />
        <Script type="module" src="/assets/motion/motion.js" strategy="afterInteractive" />
        <Script type="module" src="/assets/layout/layout.js" strategy="afterInteractive" />
        {/* Cookieless visit counts; see lib/analytics.ts and the privacy section. */}
        <Script id="posthog-init" strategy="afterInteractive">
          {posthogInitScript()}
        </Script>
      </body>
    </html>
  );
}
