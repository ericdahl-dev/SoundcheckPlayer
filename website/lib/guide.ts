import type { Shot } from "@/lib/screenshots";
import { SITE_NAME, SITE_URL, TESTFLIGHT_URL, betaCta } from "@/lib/site";

// The parts every guide under /virtual-soundcheck is made of, and the structured data built from them. A guide's
// words live in one data file (lib/virtualSoundcheck.ts, lib/guides/*.ts). The page renders that file, and its HowTo
// and FAQPage data come from the same strings, so the page and the data never say different things.
//
// Links inside a guide's text are written [words](href). The page draws them as links; the structured data and
// llms-full.txt get the words alone (plain()).

// A step may carry a screenshot (`shot`, an entry of SHOTS or GUIDE_SHOTS in lib/screenshots.ts), which the page
// shows under its words (components/GuideStep.tsx).
export type Step = { name: string; text: string; shot?: Shot };

export type QuestionEntry = { id: string; question: string; answer: string; link?: { text: string; href: string } };

// A section of a guide: a heading, paragraphs and, if it has one, a list.
export type Section = { id: string; heading: string; paragraphs: string[]; bullets?: string[] };

// A document a guide's facts come from, listed at the end of the page.
export type Source = { text: string; href: string; covers: string };

export type Guide = {
  path: string;
  // The page's H1, and its browser title unless `searchTitle` is set.
  title: string;
  // The browser title, when it differs from the H1: worded for search results, 60 characters or fewer. It may start
  // with a capital ("Virtual soundcheck on ..."), as the first word of a title; the page's own text keeps it lowercase.
  searchTitle?: string;
  description: string;
  lead: string;
  intro: string[];
  // Sections before the steps, the steps (a HowTo), then sections after them.
  before: Section[];
  howTo: { id: string; title: string; intro: string[]; steps: Step[]; after?: string[] };
  after: Section[];
  faq: QuestionEntry[];
  sources: Source[];
  smallPrint: string[];
};

export type Part = { text: string; href?: string };

// A string with [words](href) links, cut into plain parts and link parts.
export function parts(text: string): Part[] {
  const out: Part[] = [];
  let last = 0;
  for (const m of text.matchAll(/\[([^\]]+)\]\(([^)\s]+)\)/g)) {
    if (m.index > last) out.push({ text: text.slice(last, m.index) });
    out.push({ text: m[1], href: m[2] });
    last = m.index + m[0].length;
  }
  if (last < text.length) out.push({ text: text.slice(last) });
  return out;
}

// The words of a string with its links taken out, as a reader sees them.
export function plain(text: string): string {
  return parts(text)
    .map((part) => part.text)
    .join("");
}

// "How do I get SoundcheckPlayer?", the last question of every guide. It follows betaCta() in lib/site.ts.
export function getItEntry(testflightUrl: string | null = TESTFLIGHT_URL): QuestionEntry {
  const cta = betaCta(testflightUrl);
  const get = cta.testflight
    ? { text: "Join the public beta on TestFlight", href: cta.href }
    : { text: "Leave your email on the home page", href: `/${cta.href}` };
  return {
    id: "get",
    question: "How do I get SoundcheckPlayer?",
    answer: `It is in testing. ${get.text}${cta.testflight ? "." : " to get the TestFlight invite."}`,
    link: get,
  };
}

// schema.org data for a guide's steps and its questions, built from the strings the page shows.
export function guideHowToJsonLd(title: string, steps: Step[]) {
  return {
    "@context": "https://schema.org",
    "@type": "HowTo",
    name: title,
    step: steps.map((step, i) => ({
      "@type": "HowToStep",
      position: i + 1,
      name: step.name,
      text: plain(step.text),
    })),
  };
}

export function guideFaqJsonLd(entries: QuestionEntry[]) {
  return {
    "@context": "https://schema.org",
    "@type": "FAQPage",
    mainEntity: entries.map((entry) => ({
      "@type": "Question",
      name: entry.question,
      acceptedAnswer: { "@type": "Answer", text: plain(entry.answer) },
    })),
  };
}

// Where a guide sits: the home page, the main guide (the link above the guide's H1), then the guide itself.
export function guideBreadcrumbJsonLd(guide: Pick<Guide, "title" | "path">) {
  const trail = [
    { name: SITE_NAME, item: `${SITE_URL}/` },
    { name: "How to do a virtual soundcheck", item: `${SITE_URL}/virtual-soundcheck` },
    { name: guide.title, item: `${SITE_URL}${guide.path}` },
  ];
  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: trail.map((crumb, i) => ({ "@type": "ListItem", position: i + 1, ...crumb })),
  };
}
