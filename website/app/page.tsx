import { BetaSignup } from "@/components/BetaSignup";
import { Screenshot } from "@/components/Screenshot";
import { questions } from "@/lib/questions";
import { SHOTS } from "@/lib/screenshots";
import { SITE_NAME, TESTFLIGHT_URL, betaCta, showRecorderLink } from "@/lib/site";
import { jsonLdText, softwareApplicationJsonLd } from "@/lib/structuredData";

const cta = betaCta();
const ctaTrack = { "data-track": "join_beta_clicked", "data-track-destination": cta.testflight ? "testflight" : "signup" };

export default function Home() {
  return (
    <>
      {/* For search engines: what the app is, restating this page (lib/structuredData.ts). */}
      <script
        type="application/ld+json"
        dangerouslySetInnerHTML={{ __html: jsonLdText(softwareApplicationJsonLd()) }}
      />
      <header className="site-header">
        <div className="wrap header-inner">
          <a href="/" className="brand">
            {/* eslint-disable-next-line @next/next/no-img-element */}
            <img src="/images/app-icon-256.png" width={32} height={32} alt="" />
            <span>{SITE_NAME}</span>
          </a>
          <a href={cta.href} className="button button--small" {...ctaTrack}>
            Get the beta
          </a>
        </div>
      </header>

      <main id="main" tabIndex={-1}>
        <section className="hero">
          <div className="wrap hero-grid">
            <div className="hero-copy">
              <h1>Play your Stems back into the Mixer for a virtual soundcheck.</h1>
              {/* Under the title, so the title starts where showrecorder.app's does (#100). */}
              <p className="eyebrow">Virtual soundcheck app for iPhone, iPad and Mac</p>
              <p className="lede">
                SoundcheckPlayer is a virtual soundcheck app. It plays a band&apos;s multitrack Stems from an iPhone,
                iPad and Mac back into the Mixer over USB, each Stem on its own channel. Mix the band without the band.
              </p>
              <p className="hero-what">
                A virtual soundcheck (or virtual sound check) plays a recorded show back through the Mixer&apos;s
                channels, so you can set the mix with no band on stage: before a gig, at rehearsal or ahead of a
                church service. On an X Air (XR18 and MR18), SoundcheckPlayer switches the channels to USB for you.
              </p>
              <p className="hero-actions">
                <a href={cta.href} className="button" {...ctaTrack}>
                  Get the beta
                </a>
                <span className="hero-note">In testing now. Join the list for the TestFlight invite.</span>
              </p>
            </div>
            <div className="hero-shot">
              <Screenshot shot={SHOTS.player} priority />
            </div>
          </div>
        </section>

        <section className="band" aria-labelledby="play-title">
          <div className="wrap split">
            <div>
              <h2 id="play-title">Play what you recorded</h2>
              <div className="cards">
                <article className="card">
                  <h3>ShowRecorder Takes with Markers</h3>
                  <p>
                    Pick a Take from a Show recorded with{" "}
                    <a href={showRecorderLink()}>ShowRecorder</a>. Its Markers come along, so you can jump straight to
                    the song you want to work on.
                  </p>
                </article>
                <article className="card">
                  <h3>A Folder of Stems from your DAW</h3>
                  <p>
                    A multitrack export works too. Pick a Folder of Stems in WAV, AIFF, Apple Lossless, AAC, FLAC and
                    MP3, at any common sample rate, and set which channel each Stem plays on.
                  </p>
                </article>
              </div>
            </div>
            <Screenshot shot={SHOTS.takes} />
          </div>
        </section>

        <section aria-labelledby="mixer-title">
          <div className="wrap">
            <h2 id="mixer-title">Your Mixer</h2>
            <div className="cards cards--two">
              <article className="card">
                <h3>X Air (XR18 and MR18)</h3>
                <p>
                  SoundcheckPlayer switches the channels it plays on to USB before it plays, and Restore puts them back
                  the way they were when you&apos;re done.
                </p>
              </article>
              <article className="card">
                <h3>Other Mixers</h3>
                <p>
                  The app shows a hand-set list: which channels to set to USB on the Mixer. Switch them yourself, then
                  play.
                </p>
              </article>
            </div>
          </div>
        </section>

        <section className="band" aria-labelledby="prep-title">
          <div className="wrap split split--flip">
            <div>
              <h2 id="prep-title">Prep before you get to the Mixer</h2>
              <p>
                Preview mixes every Stem to stereo on the phone speaker. Learn the songs and find your Markers on the
                way to the gig, then plug in and soundcheck for real.
              </p>
            </div>
            <Screenshot shot={SHOTS.preview} />
          </div>
        </section>

        {/* Short answers to what people ask about the app. The words are in lib/questions.ts. */}
        <section id="questions" aria-labelledby="questions-title">
          <div className="wrap narrow">
            <h2 id="questions-title">Questions</h2>
            <div className="cards">
              {questions().map((f) => (
                <article className="card" key={f.q}>
                  <h3>{f.q}</h3>
                  <p>{f.a}</p>
                </article>
              ))}
            </div>
          </div>
        </section>

        <section id="beta" className="beta" aria-labelledby="beta-title">
          <div className="wrap narrow">
            <h2 id="beta-title">Get the beta</h2>
            <p>
              SoundcheckPlayer is in testing on iPhone, iPad and Mac. Leave your email and you&apos;ll get the TestFlight
              invite when the public beta opens.
            </p>
            {TESTFLIGHT_URL && (
              <p>
                <a href={TESTFLIGHT_URL} className="button" {...ctaTrack}>
                  Join on TestFlight
                </a>
              </p>
            )}
            <BetaSignup />
          </div>
        </section>

        <section id="privacy" className="privacy" aria-labelledby="privacy-title">
          <div className="wrap narrow">
            <h2 id="privacy-title">Privacy</h2>
            <p>
              This site counts visits with PostHog, with no cookies and nothing stored in your browser. PostHog works
              out a visitor from an anonymous hash that changes every day and does not keep your IP address. It also
              counts clicks on Get the beta and sign-ups.
            </p>
            <p>
              The beta list is kept on Buttondown. It holds your email address and that you asked about
              SoundcheckPlayer. Every email has a one-click unsubscribe.
            </p>
          </div>
        </section>
      </main>

      <footer className="site-footer">
        <div className="wrap">
          <p>
            Made by the maker of <a href={showRecorderLink()}>ShowRecorder</a>.
          </p>
          <nav aria-label="Footer">
            <ul className="footer-links">
              <li>
                <a href="#privacy">Privacy</a>
              </li>
              <li>
                {/* TODO(Eric): choose a SoundcheckPlayer support address or page. Until then, ShowRecorder's support page. */}
                <a href={showRecorderLink("/support")}>Support</a>
              </li>
            </ul>
          </nav>
          <p className="legal">
            SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, XR18 and
            MR18 are trademarks of their owners and are named only to describe compatibility.
          </p>
          <p className="legal">Copyright 2026 Eric Dahl</p>
        </div>
      </footer>
    </>
  );
}
