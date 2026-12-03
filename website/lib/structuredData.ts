import { FAQ } from "@/lib/faq";
import { SHOTS } from "@/lib/screenshots";
import { SITE_DESCRIPTION, SITE_NAME, SITE_URL } from "@/lib/site";

// schema.org data for search engines, in a <script type="application/ld+json"> on the page. It only restates what the
// page says. No offers, price, rating, review or download link: the app has no price and no App Store listing yet,
// so add those here only when the page states them. FAQPage only where a page prints a real FAQ: /support (below)
// and /virtual-soundcheck (lib/virtualSoundcheck.ts).
export function softwareApplicationJsonLd() {
  return {
    "@context": "https://schema.org",
    "@type": "SoftwareApplication",
    name: SITE_NAME,
    url: SITE_URL,
    description: SITE_DESCRIPTION,
    applicationCategory: "MultimediaApplication",
    // "iPhone, iPad and Mac" on the page; the versions are project.yml's deployment targets (iOS 26.0, macOS 26.0).
    // Change them here when project.yml changes.
    operatingSystem: "iOS 26, iPadOS 26, macOS 26",
    image: `${SITE_URL}/images/app-icon-256.png`,
    screenshot: Object.values(SHOTS).map((shot) => ({
      "@type": "ImageObject",
      url: `${SITE_URL}${shot.dark}`,
      contentUrl: `${SITE_URL}${shot.dark}`,
      width: shot.width,
      height: shot.height,
      caption: shot.alt,
    })),
    // The footer's copyright line.
    author: { "@type": "Person", name: "Eric Dahl" },
  };
}

// /support's questions (lib/faq.ts), as FAQPage data: the same list the page prints, each answer's paragraphs joined.
export function supportFaqJsonLd() {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: FAQ.map((entry) => ({
      "@type": "Question",
      name: entry.question,
      acceptedAnswer: { "@type": "Answer", text: entry.answer.join(" ") },
    })),
  };
}

// The JSON for a script tag. "<" is escaped so no text in it can close the tag.
export function jsonLdText(data: unknown): string {
  return JSON.stringify(data).replace(/</g, "\\u003c");
}
