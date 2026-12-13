import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { ChatButton } from "@/components/ChatButton";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { type FaqEntry, supportFaq } from "@/lib/faq";
import { pageMetadata } from "@/lib/pageMetadata";
import { CONTACT_EMAIL, SITE_NAME, SUPPORT_CONTACT_URL, TESTFLIGHT_URL, betaCta } from "@/lib/site";
import { jsonLdText, supportFaqJsonLd } from "@/lib/structuredData";

// /support: the app's support address. A short FAQ (lib/faq.ts, only what is true today) and one contact, which
// comes from SUPPORT_CONTACT_URL in lib/site.ts. The FAQ is also printed as FAQPage structured data, from the same
// list (supportFaqJsonLd in lib/structuredData.ts).

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: "SoundcheckPlayer help: folders, USB switching, Restore",
  description:
    "Help for the SoundcheckPlayer beta: choosing a folder of Stems, switching an XR18 or MR18 to USB, Restore, the hand-set list, Preview and contact.",
  path: "/support",
});

// A paragraph of an answer, with the entry's link (if any) around the words it names. The text stays the same.
function Paragraph({ text, link }: { text: string; link?: FaqEntry["link"] }) {
  const at = link ? text.indexOf(link.text) : -1;
  if (!link || at < 0) return <p>{text}</p>;
  return (
    <p>
      {text.slice(0, at)}
      <a href={link.href}>{link.text}</a>
      {text.slice(at + link.text.length)}
    </p>
  );
}

export default function SupportPage() {
  return <SupportView />;
}

// The page for a given TestFlight link (TESTFLIGHT_URL by default), so the tests can see it with none. "How do I get
// it?" carries the one way to get the beta: the TestFlight link while there is one, so the sign-up line under the
// questions shows only while there isn't.
export function SupportView({ testflightUrl = TESTFLIGHT_URL }: { testflightUrl?: string | null }) {
  const faq = supportFaq(testflightUrl);
  return (
    <>
      {/* For search engines: the questions below as FAQPage data, built from the same list (lib/faq.ts). */}
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(supportFaqJsonLd()) }} />
      <SiteHeader current="support" />
      <main id="main" tabIndex={-1}>
        <div className="doc">
        <section>
          <div className="wrap doc-body">
            <h1>Support</h1>
            <p>
              In {SITE_NAME} you choose a folder, not a file: if the picker seems to take{" "}
              <a href="#one-file">only one file</a>, that is why. The answers after it cover switching the Mixer to USB, Restore,
              the hand-set list and Preview. If your question is not here, <a href="#contact">ask the developer</a>.
            </p>

            <h2 id="questions">Common questions</h2>
            {faq.map((entry) => (
              <div key={entry.id} className="faq-entry">
                <h3 id={entry.id}>{entry.question}</h3>
                {entry.answer.map((paragraph) => (
                  <Paragraph key={paragraph} text={paragraph} link={entry.link} />
                ))}
              </div>
            ))}
            {!betaCta(testflightUrl).testflight && (
              <p>
                The sign-up for the beta is <a href="/#beta">on the home page</a>.
              </p>
            )}
          </div>
        </section>

        <section id="contact" className="doc-band" aria-labelledby="contact-title">
          <div className="wrap doc-body">
            <h2 id="contact-title">Contact</h2>
            <p>
              Help comes from Eric Dahl, the developer. Email <a href={SUPPORT_CONTACT_URL}>{CONTACT_EMAIL}</a>, or
              chat with the developer here:
            </p>
            <ChatButton />
            <p>
              It helps to say which iPhone, iPad or Mac you have, your Mixer or audio interface, and what happened.
            </p>
            <p>
              What the app and this site do with your information is on the <a href="/privacy">privacy page</a>.
            </p>
          </div>
        </section>
        </div>
      </main>
      <SiteFooter campaign="support" />
    </>
  );
}
