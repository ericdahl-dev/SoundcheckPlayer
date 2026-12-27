import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { Answer } from "@/components/GuidePage";
import { Rich } from "@/components/Rich";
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
  GUIDES_BY_MIXER,
  HOWTO_TITLE,
  LIMITS_SECTION,
  PAGE_PATH,
  PAGE_TITLE,
  RECORD_SECTION,
  STEPS,
  faqJsonLd,
  howToJsonLd,
  virtualSoundcheckFaq,
} from "@/lib/virtualSoundcheck";

// /virtual-soundcheck: how to play a show's Stems back into any Mixer, for a live-sound engineer. The steps for one
// Mixer family are on their own pages, listed under "Guides by Mixer". The words are in
// lib/virtualSoundcheck.ts, with a source for each fact; the HowTo and FAQPage data are built from the same strings.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: PAGE_TITLE,
  description:
    "A virtual soundcheck (or virtual sound check) plays a show's multitrack back into the same Mixer, each track on its own channel. Step by step, any Mixer.",
  path: PAGE_PATH,
});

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
                  band on stage: a virtual soundcheck, or virtual sound check. Here is how, with {SITE_NAME} and any
                  Mixer that takes audio back over USB.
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
                has been tested on a real XR18, from an iPhone and from a Mac, and on a real MR18. Playing from an iPad
                has not been confirmed on real hardware yet.
              </p>
              <ol className="steps">
                {STEPS.map((step) => (
                  <GuideStep key={step.name} step={step} />
                ))}
              </ol>
            </div>
          </section>

          <section aria-labelledby="guides">
            <div className="wrap doc-body guide-body">
              <h2 id="guides">Guides by Mixer</h2>
              <p>The steps for one Mixer, with what the Mixer itself needs and where its manual says so.</p>
              <ul>
                {GUIDES_BY_MIXER.map((guide) => (
                  <li key={guide.href}>
                    <a href={guide.href}>{guide.text}</a>: {guide.note}
                  </li>
                ))}
              </ul>
            </div>
          </section>

          <section className="doc-band" aria-labelledby="source">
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
              <p>
                <a href="/virtual-soundcheck/export-stems-from-daw">How to export Stems from Reaper, Logic Pro or Pro Tools</a>
              </p>
            </div>
          </section>

          {/* What to record, then what a virtual soundcheck can't do: text sections in the page's usual style. */}
          {[RECORD_SECTION, LIMITS_SECTION].map((section, i) => (
            <section key={section.id} className={i ? "doc-band" : undefined} aria-labelledby={section.id}>
              <div className="wrap doc-body">
                <h2 id={section.id}>{section.heading}</h2>
                {section.paragraphs.map((p) => (
                  <p key={p}>
                    <Rich text={p} />
                  </p>
                ))}
              </div>
            </section>
          ))}

          <section aria-labelledby="compare">
            <div className="wrap doc-body">
              <h2 id="compare">A laptop with a DAW, or a phone with {SITE_NAME}</h2>
              <p>
                A laptop with a DAW can do much more. {SITE_NAME} does one job: it plays. How to do it from a phone is in{" "}
                <a href="/virtual-soundcheck/iphone">a virtual soundcheck on an iPhone, without a laptop</a>.
              </p>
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

          <section className="doc-band" aria-labelledby="questions">
            <div className="wrap doc-body">
              <h2 id="questions">Questions</h2>
              <p>
                Questions about one setup are in its guide: the <a href="/virtual-soundcheck/xr18">XR18 and MR18 guide</a>{" "}
                (switching, the MR18, your Mixer&apos;s settings) and{" "}
                <a href="/virtual-soundcheck/iphone">a virtual soundcheck on an iPhone, without a laptop</a>.
              </p>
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

          <section aria-labelledby="small-print">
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
