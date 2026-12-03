import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { FAQ } from "@/lib/faq";
import { pageMetadata } from "@/lib/pageMetadata";
import { SITE_NAME, SUPPORT_CONTACT_URL } from "@/lib/site";

// /support: the app's support address. A short FAQ (lib/faq.ts, only what is true today) and one contact, which
// comes from SUPPORT_CONTACT_URL in lib/site.ts. No structured data here; the FAQ is plain data so it can be marked
// up from lib/faq.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: "Support",
  description:
    "Answers about SoundcheckPlayer: the audio files it plays, switching an X Air Mixer to USB and Restore, the hand-set list and Preview. And how to get help.",
  path: "/support",
});

export default function SupportPage() {
  return (
    <>
      <SiteHeader />
      <main id="main" tabIndex={-1}>
        <section className="doc">
          <div className="wrap narrow">
            <h1>Support</h1>
            <p>
              {SITE_NAME} is in testing, so this page is short. These are the questions that have answers today.
              If yours is not here, <a href="#contact">ask the developer</a>.
            </p>

            <h2 id="questions">Common questions</h2>
            {FAQ.map((entry) => (
              <div key={entry.id} className="faq-entry">
                <h3 id={entry.id}>{entry.question}</h3>
                {entry.answer.map((paragraph) => (
                  <p key={paragraph}>{paragraph}</p>
                ))}
              </div>
            ))}
            <p>
              The sign-up for the beta is <a href="/#beta">on the home page</a>.
            </p>
          </div>
        </section>

        <section id="contact" className="doc band" aria-labelledby="contact-title">
          <div className="wrap narrow">
            <h2 id="contact-title">Contact</h2>
            <p>
              Help comes from Eric Dahl, the developer. {SITE_NAME} does not have its own support address yet, so for
              now use <a href={SUPPORT_CONTACT_URL}>the ShowRecorder support page</a> and say that your question is
              about {SITE_NAME}.
            </p>
            <p>
              It helps to say which iPhone, iPad or Mac you have, your Mixer or audio interface, and what happened.
            </p>
            <p>
              What the app and this site do with your information is on the <a href="/privacy">privacy page</a>.
            </p>
          </div>
        </section>
      </main>
      <SiteFooter campaign="support" />
    </>
  );
}
