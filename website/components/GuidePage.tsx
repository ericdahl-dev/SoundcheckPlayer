import { GuideStep } from "@/components/GuideStep";
import { Rich } from "@/components/Rich";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { type Guide, type QuestionEntry, type Section, guideBreadcrumbJsonLd, guideFaqJsonLd, guideHowToJsonLd } from "@/lib/guide";
import type { Campaign } from "@/lib/site";
import { jsonLdText } from "@/lib/structuredData";

// A guide under /virtual-soundcheck, drawn from its data file (lib/guides/*.ts): the title and lead, the sections
// before the steps, the steps as a HowTo, the sections after, the questions as an FAQPage, the sources and the small
// print. The look is the main guide's (app/virtual-soundcheck/page.tsx): the same classes, every other section on a
// band.

// An answer, with its link (if any) around the words it names. The text stays exactly the answer string.
export function Answer({ entry }: { entry: QuestionEntry }) {
  const at = entry.link ? entry.answer.indexOf(entry.link.text) : -1;
  if (!entry.link || at < 0) {
    return (
      <p>
        <Rich text={entry.answer} />
      </p>
    );
  }
  return (
    <p>
      <Rich text={entry.answer.slice(0, at)} />
      <a href={entry.link.href}>{entry.link.text}</a>
      <Rich text={entry.answer.slice(at + entry.link.text.length)} />
    </p>
  );
}

function SectionBody({ section }: { section: Section }) {
  return (
    <>
      <h2 id={section.id}>{section.heading}</h2>
      {section.paragraphs.map((p) => (
        <p key={p}>
          <Rich text={p} />
        </p>
      ))}
      {section.bullets && (
        <ul>
          {section.bullets.map((b) => (
            <li key={b}>
              <Rich text={b} />
            </li>
          ))}
        </ul>
      )}
    </>
  );
}

export function GuidePage({ guide, campaign }: { guide: Guide; campaign: Campaign }) {
  // Sections after the intro alternate plain and banded, as on the main guide.
  const blocks: { key: string; body: React.ReactNode }[] = [
    ...guide.before.map((s) => ({ key: s.id, body: <SectionBody section={s} /> })),
    {
      key: guide.howTo.id,
      body: (
        <>
          <h2 id={guide.howTo.id}>{guide.howTo.title}</h2>
          {guide.howTo.intro.map((p) => (
            <p key={p}>
              <Rich text={p} />
            </p>
          ))}
          <ol className="steps">
            {guide.howTo.steps.map((step) => (
              <GuideStep key={step.name} step={step} />
            ))}
          </ol>
          {guide.howTo.after?.map((p) => (
            <p key={p}>
              <Rich text={p} />
            </p>
          ))}
        </>
      ),
    },
    ...guide.after.map((s) => ({ key: s.id, body: <SectionBody section={s} /> })),
    {
      key: "questions",
      body: (
        <>
          <h2 id="questions">Questions</h2>
          <div className="faq">
            {guide.faq.map((entry) => (
              <div key={entry.id} className="faq__item faq-entry">
                <h3 id={entry.id}>{entry.question}</h3>
                <Answer entry={entry} />
              </div>
            ))}
          </div>
        </>
      ),
    },
    {
      key: "sources",
      body: (
        <>
          <h2 id="sources">Sources</h2>
          <ul>
            {guide.sources.map((source) => (
              <li key={source.href}>
                <a href={source.href}>{source.text}</a>: {source.covers}
              </li>
            ))}
          </ul>
        </>
      ),
    },
    {
      key: "small-print",
      body: (
        <>
          <h2 id="small-print">Small print</h2>
          {guide.smallPrint.map((p) => (
            <p key={p}>
              <Rich text={p} />
            </p>
          ))}
        </>
      ),
    },
  ];
  return (
    <>
      <SiteHeader current="guide" />
      <main id="main" tabIndex={-1}>
        <script
          type="application/ld+json"
          dangerouslySetInnerHTML={{ __html: jsonLdText(guideHowToJsonLd(guide.howTo.title, guide.howTo.steps)) }}
        />
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(guideFaqJsonLd(guide.faq)) }} />
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(guideBreadcrumbJsonLd(guide)) }} />
        <div className="doc">
          <section aria-labelledby="guide-h">
            <div className="wrap doc-body guide-body">
              <p className="t-small muted">
                <a href="/virtual-soundcheck">How to do a virtual soundcheck</a>
              </p>
              <h1 id="guide-h">{guide.title}</h1>
              <p className="t-lead">
                <Rich text={guide.lead} />
              </p>
              {guide.intro.map((p) => (
                <p key={p}>
                  <Rich text={p} />
                </p>
              ))}
            </div>
          </section>
          {blocks.map((block, i) => (
            <section key={block.key} className={i % 2 === 0 ? "doc-band" : undefined}>
              <div className="wrap doc-body guide-body">{block.body}</div>
            </section>
          ))}
        </div>
      </main>
      <SiteFooter campaign={campaign} />
    </>
  );
}
