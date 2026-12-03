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
};

export const viewport: Viewport = {
  // Dark first; a light system appearance gets the light theme (globals.css).
  themeColor: [
    { media: "(prefers-color-scheme: light)", color: "#ffffff" },
    { color: "#0e1013" },
  ],
  colorScheme: "dark light",
};

export default function RootLayout({ children }: { children: React.ReactNode }) {
  return (
    <html lang="en">
      <body>
        <a className="skip-link" href="#main">
          Skip to content
        </a>
        {children}
        {/* Click-to-load support chat on every page; nothing loads from the chat server until it is pressed. */}
        <ChatBubble />
        {/* Cookieless visit counts; see lib/analytics.ts and the privacy section. */}
        <Script id="posthog-init" strategy="afterInteractive">
          {posthogInitScript()}
        </Script>
      </body>
    </html>
  );
}
