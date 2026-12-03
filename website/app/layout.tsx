import type { Metadata, Viewport } from "next";
import Script from "next/script";
import { posthogInitScript } from "@/lib/analytics";
import { SITE_DESCRIPTION, SITE_NAME, SITE_URL } from "@/lib/site";
import "./globals.css";

const TITLE = `${SITE_NAME}: play your Stems back into the mixer`;

export const metadata: Metadata = {
  metadataBase: new URL(SITE_URL),
  title: TITLE,
  description: SITE_DESCRIPTION,
  applicationName: SITE_NAME,
  alternates: { canonical: "/" },
  openGraph: { siteName: SITE_NAME, type: "website", url: "/", title: TITLE, description: SITE_DESCRIPTION },
  twitter: { card: "summary", title: TITLE, description: SITE_DESCRIPTION },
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
        {/* Cookieless visit counts; see lib/analytics.ts and the privacy section. */}
        <Script id="posthog-init" strategy="afterInteractive">
          {posthogInitScript()}
        </Script>
      </body>
    </html>
  );
}
