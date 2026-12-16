import { expect } from "vitest";
import { renderToStaticMarkup } from "react-dom/server";
import RootLayout from "@/app/layout";

// A page inside the layout, as tests read it: the HTML, the words a visitor reads, and where its links go.
export function renderPage(page: React.ReactElement) {
  const html = renderToStaticMarkup(<RootLayout>{page}</RootLayout>);
  const main = html.match(/<main[\s\S]*?<\/main>/)?.[0] ?? "";
  const text = textOf(html);
  // The page's own words, without the header's and footer's menus, for checks about what the page itself claims.
  const mainText = textOf(main);
  const hrefs = [...html.matchAll(/href="([^"]+)"/g)].map((m) => m[1].replace(/&amp;/g, "&"));
  const footer = html.match(/<footer[\s\S]*?<\/footer>/)?.[0] ?? "";
  return { html, text, mainText, hrefs, main, footer };
}

// The words a visitor reads in some HTML.
function textOf(html: string) {
  return html
    .replace(/<script[\s\S]*?<\/script>/g, " ")
    .replace(/<style[\s\S]*?<\/style>/g, " ")
    .replace(/<\/?(?:a|span|strong|em|b|i|code)\b[^>]*>/g, "") // inline tags add no space: "TestFlight</a>." reads "TestFlight."
    .replace(/<[^>]+>/g, " ")
    .replace(/&#x27;|&apos;/g, "'")
    .replace(/&quot;/g, '"')
    .replace(/&gt;/g, ">")
    .replace(/&lt;/g, "<")
    .replace(/&amp;/g, "&")
    .replace(/\s+/g, " ");
}

// What no page may say: a price, a legal claim nobody checked, a rating, or the Cambridge-MT test Stems.
export function expectNoInventedClaims(text: string) {
  expect(text).not.toMatch(/\$\s?\d|\bprice|pricing|subscription|free trial|free to download|\bfree\b/i);
  expect(text).not.toMatch(/GDPR|CCPA|COPPA|HIPAA|compliant|compliance|certified/i);
  expect(text).not.toMatch(/\bstars?\b|\brated\b|\breviews?\b|award|testimonial/i);
  expect(text).not.toMatch(/Scarlett|Maracas|Cabasa|Elec ?Piano|Percussion|Drums/i);
  expect(text).not.toMatch(/Virtual Soundcheck/);
  expect(text).not.toMatch(/!|—/);
  // The name is never glued to the next word (it is followed by a space, punctuation, or ".app" / ".json").
  expect(text).not.toMatch(/SoundcheckPlayer[a-z]/);
}
