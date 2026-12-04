import type { Metadata } from "next";
import { SITE_NAME } from "@/lib/site";

// Exported as 404.html, which nginx serves with a 404 status for any address that is not a page. Next adds
// <meta name="robots" content="noindex"> itself. No canonical address and no share card: the layout's describe the
// home page, and this page is served at whatever address was asked for.
export const metadata: Metadata = {
  title: { absolute: `Page not found - ${SITE_NAME}` },
  description: "There is no page at this address.",
  alternates: { canonical: null },
  openGraph: null,
  twitter: null,
};

export default function NotFound() {
  return (
    <main id="main" tabIndex={-1}>
      <section className="section">
        <div className="wrap">
          <h1>Page not found</h1>
          <p>There is no page at this address.</p>
          <p>
            <a href="/" className="btn btn--primary">
              Go to the home page
            </a>
          </p>
        </div>
      </section>
    </main>
  );
}
