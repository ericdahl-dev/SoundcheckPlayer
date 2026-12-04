import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuideStep } from "@/components/GuideStep";
import { Screenshot } from "@/components/Screenshot";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { pageMetadata } from "@/lib/pageMetadata";
import { SHOTS } from "@/lib/screenshots";
import { SITE_NAME, showRecorderLink } from "@/lib/site";
import { jsonLdText } from "@/lib/structuredData";
import {
  COMPARISON,
  FORMATS,
  HOWTO_TITLE,
  OTHER_MIXERS,
  PAGE_PATH,
  PAGE_TITLE,
  STEPS,
  type QuestionEntry,
  faqJsonLd,
  howToJsonLd,
  virtualSoundcheckFaq,
} from "@/lib/virtualSoundcheck";

// /virtual-soundcheck: how to play a show's Stems back into the Mixer, for a live-sound engineer. The words are in
// lib/virtualSoundcheck.ts, with a source for each fact; the HowTo and FAQPage data are built from the same strings.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: PAGE_TITLE,
  description:
    "Play a show's multitrack back into the same Mixer, each Stem on its own channel, and mix without the band. Step by step with an XR18 or MR18.",
  path: PAGE_PATH,
});

// An answer, with its link (if any) around the words it names. The text stays exactly the answer string.
function Answer({ entry }: { entry: QuestionEntry }) {
  if (!entry.link) return <p>{entry.answer}</p>;
  const at = entry.answer.indexOf(entry.link.text);
  if (at < 0) return <p>{entry.answer}</p>;
  return (
    <p>
      {entry.answer.slice(0, at)}
      <a href={entry.link.href}>{entry.link.text}</a>
      {entry.answer.slice(at + entry.link.text.length)}
    </p>
  );
}

export default function VirtualSoundcheckPage() {
  const faq = virtualSoundcheckFaq();
  return (
    <>
      <SiteHeader current="guide" />
      <main id="main" tabIndex={-1}>
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(howToJsonLd()) }} />
        <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(faqJsonLd()) }} />

        <div className="doc">
          <section aria-labelledby="guide-h">
            <div className="wrap grid doc-intro">
              <div className="span-6 doc-body">
                <h1 id="guide-h">{PAGE_TITLE}</h1>
                <p className="t-lead">
                  Record every channel of a show, then play it back into the same Mixer and mix it again with no
                  band on stage. Here is how, with an X Air Mixer and {SITE_NAME}.
                </p>
                <h2 id="what">What a virtual soundcheck is, and why</h2>
                <p>
                  You record every channel of a show to its own track. Later you play those tracks back into the same
                  Mixer, each on the channel it came from, in place of the live inputs.
                </p>
                <p>
                  Then you can work on the mix with an empty stage: EQ, dynamics, effects and monitor mixes.
                  Rework a song that went wrong, or let a new engineer practice on a real show.
                </p>
              </div>
              <div className="span-5 start-8">
                <Screenshot shot={SHOTS.ipadPlayer} priority />
              </div>
            </div>
          </section>

          <section className="doc-band" aria-labelledby="how">
            <div className="wrap doc-body">
              <h2 id="how">{HOWTO_TITLE}</h2>
              <p>
                {SITE_NAME} plays the Stems from an iPhone or Mac into the Mixer over USB, each on its own channel. It
                has been tested on a real XR18, from an iPhone and from a Mac.
              </p>
              <ol className="steps">
                {STEPS.map((step) => (
                  <GuideStep key={step.name} step={step} />
                ))}
              </ol>
              <p>{OTHER_MIXERS}</p>
            </div>
          </section>

          <section aria-labelledby="source">
            <div className="wrap doc-body">
              <h2 id="source">Where the multitrack comes from</h2>
              <h3>Record it with ShowRecorder</h3>
              <p>
                ShowRecorder records every channel the Mixer sends over USB, each to its own file, on an iPhone or
                iPad. It is a separate app from the same maker, and its Takes keep their Markers.
              </p>
              <p>
                <a href={showRecorderLink("/", "virtual-soundcheck")}>More about ShowRecorder</a>
              </p>
              <h3>Or export Stems from a DAW</h3>
              <p>
                {`Export one file per channel. ${SITE_NAME} plays ${FORMATS}. Files are converted to the interface's rate as they play. Start a file's name with its channel number, like "01 Kick", and it plays on that channel.`}
              </p>
            </div>
          </section>

          <section className="doc-band" aria-labelledby="compare">
            <div className="wrap doc-body">
              <h2 id="compare">A laptop with a DAW, or a phone with {SITE_NAME}</h2>
              <p>A laptop with a DAW can do much more. {SITE_NAME} does one job: it plays.</p>
              <div className="table-scroll" role="region" aria-labelledby="compare-caption" tabIndex={0}>
                <table className="compare">
                  <caption id="compare-caption">A laptop with a DAW compared with a phone with {SITE_NAME}</caption>
                  <thead>
                    <tr>
                      <td />
                      <th scope="col">Laptop with a DAW</th>
                      <th scope="col">Phone with {SITE_NAME}</th>
                    </tr>
                  </thead>
                  <tbody>
                    {COMPARISON.map((row) => (
                      <tr key={row.topic}>
                        <th scope="row">{row.topic}</th>
                        <td>{row.laptop}</td>
                        <td>{row.phone}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            </div>
          </section>

          <section aria-labelledby="questions">
            <div className="wrap doc-body">
              <h2 id="questions">Questions</h2>
              <div className="faq">
                {faq.map((entry) => (
                  <div key={entry.id} className="faq__item faq-entry">
                    <h3 id={entry.id}>{entry.question}</h3>
                    <Answer entry={entry} />
                  </div>
                ))}
              </div>
            </div>
          </section>

          <section className="doc-band" aria-labelledby="small-print">
            <div className="wrap doc-body">
              <h2 id="small-print">Small print</h2>
              <p>
                &quot;virtual soundcheck&quot; is used here only to describe playing a recording back through a Mixer.
                {" "}
                {SITE_NAME} is not affiliated with Yamaha.
              </p>
            </div>
          </section>
        </div>
      </main>
      <SiteFooter campaign="virtual-soundcheck" />
    </>
  );
}
