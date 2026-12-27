import { BetaSignup } from "@/components/BetaSignup";
import { Screenshot } from "@/components/Screenshot";
import { Arrow, SiteHeader } from "@/components/SiteHeader";
import { SiteFooter } from "@/components/SiteFooter";
import { SITE_BETA_LIST, SITE_CHAT, SITE_VISITS } from "@/lib/privacy";
import { questions } from "@/lib/questions";
import { GUIDE_SHOTS, SHOTS, type Shot } from "@/lib/screenshots";
import { AUDIO_FORMATS, betaCta, showRecorderLink } from "@/lib/site";
import { homeFaqJsonLd, jsonLdText, softwareApplicationJsonLd, websiteJsonLd } from "@/lib/structuredData";

const cta = betaCta();
const ctaTrack = { "data-track": "join_beta_clicked", "data-track-destination": cta.testflight ? "testflight" : "signup" };

/* The home page, built with the taste kit (public/assets) to its dealt plan:
   type: software (page type software, site-kind software)
   deal: hero triptych; nav nav-mega; close close-word; footer footer-dark (dealt again from footer-statement: its lit
         ground repaints Get the beta in the ground's ink, a second look for the one action); rhythm dark-band (the Mixer section
         on the inverse ground); buttons arrow; mark: the app's own icon; palette: the app's own colors (start.mjs
         brand), the icon's green on the app's near-black, the ground engineers know from a dark stage; type
         Outfit (shared with showrecorder.app)
   moments: liquid-type, on the statement "Mix the band without the band."
   Every claim on this page was checked against the app's code at v0.12.0 (App/ and Packages/). Hardware: the app has
   been run on a real XR18, from an iPhone and from a Mac (Eric, 2026-12-03), and on a real MR18 (Eric, 2026-12-20; no
   record of which device played into it, so no line ties the MR18 to one). Not on an iPad, an X32 or M32 desk or a WING. */

// ShowRecorder's own iPhone frame, copied from ShowRecorder's website/public/images/iphone-dark-01-recording.jpg
// (600 x 1303). It is kept out of SHOTS: those are SoundcheckPlayer's, and the page's structured data lists them.
const RECORDING_SHOT: Shot = {
  dark: "/images/showrecorder-recording-dark.jpg",
  width: 600,
  height: 1303,
  alt: "ShowRecorder on iPhone recording Take 06, 6:21 into the show: a meter for each of 18 USB channels from Kick to Clk, with the time, a Stop button and a Marker button.",
};

export default function Home() {
  const faq = questions();
  return (
    <>
      {/* For search engines: what the app is, restating this page (lib/structuredData.ts). */}
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(softwareApplicationJsonLd()) }} />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(websiteJsonLd()) }} />
      <script type="application/ld+json" dangerouslySetInnerHTML={{ __html: jsonLdText(homeFaqJsonLd()) }} />
      <SiteHeader current="home" />

      <main id="main" tabIndex={-1}>
        {/* Hero (triptych): the headline, a collage of the app's own screens that changes set every 2.8 s, and the
            one big button. */}
        <section className="hero hero--triptych" data-enter aria-labelledby="hero-h">
          <div className="wrap">
            <div className="hero-text grid hero__grid">
              <div className="span-3">
                <h1 id="hero-h">The virtual soundcheck app</h1>
                <p className="hero__lead">
                  SoundcheckPlayer plays a show&apos;s Stems back into the Mixer over USB, each Stem on its own
                  channel. On iPhone, iPad and Mac, with iOS 26, iPadOS 26 or macOS 26.
                </p>
              </div>
              <div
                className="ly-collage span-6 start-4"
                role="img"
                aria-label="SoundcheckPlayer's own screens: the player on iPad and the Takes on iPhone; the question before it switches the Mixer to USB, Restore and the hand-set list; Preview on the phone's speaker beside the player on iPad."
              >
                <div className="ly-collage__set is-on">
                  <Piece src={SHOTS.heroIpad.dark} style={{ left: "4%", top: "6%", width: "60%", height: "70.2%" }} />
                  <Piece src={SHOTS.heroPhone.dark} style={{ left: "68%", top: "39%", width: "28%", height: "57%" }} />
                  <div className="ly-piece pc-chip" style={{ left: "4%", top: "82%", width: "58%" }}>
                    <span>192.168.1.20</span>
                    <span className="on">1-12 on USB</span>
                    <span>10 Stems</span>
                  </div>
                </div>
                <div className="ly-collage__set" aria-hidden="true">
                  <Piece src={SHOTS.switchToUsb.dark} style={{ left: "4%", top: "6%", width: "28%", height: "57%" }} />
                  <Piece src={SHOTS.restore.dark} style={{ left: "36%", top: "22%", width: "28%", height: "57%" }} />
                  <Piece src={SHOTS.handSet.dark} style={{ left: "68%", top: "39%", width: "28%", height: "57%" }} />
                </div>
                <div className="ly-collage__set" aria-hidden="true">
                  <Piece src={SHOTS.preview.dark} style={{ left: "4%", top: "6%", width: "28%", height: "57%" }} />
                  <Piece src={SHOTS.ipadPlayer.dark} style={{ left: "36%", top: "25.8%", width: "60%", height: "70.2%" }} />
                </div>
              </div>
              <div className="span-3 start-10 hero__cta">
                <a className="btn btn--primary" href={cta.href} {...ctaTrack}>
                  Get the beta
                  <Arrow />
                </a>
              </div>
            </div>
          </div>
        </section>

        {/* The statement (the dealt moment, liquid-type): what a virtual soundcheck is. */}
        <section className="section statement" id="what" aria-labelledby="what-h">
          <div className="wrap">
            <div data-moment="liquid-type" className="section-head statement__head">
              <h2 id="what-h" className="mo-lt__type">
                Mix the band without the band.
              </h2>
            </div>
            <div className="grid statement__body">
              <p className="t-lead span-6">
                SoundcheckPlayer is a virtual soundcheck app. A virtual soundcheck (or virtual sound check) plays a
                recorded show back through the Mixer&apos;s channels, each one in place of its live input, so you can
                set the mix with no band on stage.
              </p>
              <p className="t-lead span-6 start-7">
                Use it before a gig, at rehearsal or ahead of a church service. Work on EQ, dynamics, effects and
                monitor mixes, or let a new engineer practice on a real show. The steps are in the{" "}
                <a className="link-inline" href="/virtual-soundcheck">
                  virtual soundcheck guide
                </a>
                .
              </p>
            </div>
          </div>
        </section>

        {/* ShowRecorder (split-text-left): first, record the show. Where the Stems come from. */}
        <section className="section" id="record" aria-labelledby="record-h">
          <div className="wrap">
            <div className="grid grid--top">
              <div className="span-5 stack-6">
                <h2 id="record-h">First, record the show</h2>
                <p className="t-lead">
                  ShowRecorder, from the maker of SoundcheckPlayer, records every channel of the show on an iPhone or iPad, each on its own track. Play
                  the Take back with SoundcheckPlayer, or bring Stems from your DAW.
                </p>
                <a className="link" href={showRecorderLink("/", "home-section")}>
                  See ShowRecorder
                </a>
              </div>
              <div className="frame frame--split frame--shot span-6 start-7">
                <Screenshot shot={RECORDING_SHOT} />
              </div>
            </div>
          </div>
        </section>

        {/* The player (split-text-left): what plays where, beside the player itself. */}
        <section className="section" id="player" aria-labelledby="player-h">
          <div className="wrap">
            <div className="grid grid--top">
              <div className="span-5 stack-6">
                <h2 id="player-h">Every Stem on its own channel</h2>
                <p className="t-lead">
                  Each Stem plays on the USB return of its channel, and a stereo Stem on its pair. A meter for every
                  channel shows what is playing, with the Stem&apos;s name under it.
                </p>
                <ul className="facts">
                  <li>The routing chip says what the Mixer confirmed on USB, like 1-12 on USB.</li>
                  <li>Jump from Marker to Marker, or skip 10 seconds when a file has none.</li>
                  <li>It keeps playing with the screen locked, and pauses if the interface is unplugged.</li>
                </ul>
                <a className="link" href="/virtual-soundcheck">
                  See a virtual soundcheck step by step
                </a>
              </div>
              <div className="frame frame--split frame--shot span-6 start-7">
                <Screenshot shot={SHOTS.player} />
              </div>
            </div>
          </div>
        </section>

        {/* The folders (three cards, each with its screen): where the Stems come from. */}
        <section className="section" id="folders" aria-labelledby="folders-h">
          <div className="wrap">
            <div className="section-head">
              <h2 id="folders-h">
                Choose a folder of Stems and play. <span className="muted">ShowRecorder&apos;s, or one from your DAW.</span>
              </h2>
            </div>
            <div className="grid">
              <article className="card card--row card--open span-4 m-nolift">
                <h3>Stems from ShowRecorder, with Markers</h3>
                <p>
                  Choose the folder <a href={showRecorderLink()}>ShowRecorder</a> records to, or one Show or one Take
                  in it. Jump straight to the song you want.
                </p>
                <div className="panel panel--shot">
                  <Screenshot shot={SHOTS.jumpToSong} />
                </div>
              </article>
              <article className="card card--row card--open span-4 m-nolift">
                <h3>A Folder of Stems from your DAW</h3>
                <p>
                  {AUDIO_FORMATS}, at any common sample rate. A file named &quot;01 Kick&quot; plays on channel 1, and you can set any
                  file&apos;s channel.
                </p>
                <div className="panel panel--shot">
                  <Screenshot shot={SHOTS.folderOfStems} />
                </div>
              </article>
              <article className="card card--row card--open span-4 m-nolift">
                <h3>Two copies of the Stems fill the Gaps</h3>
                <p>
                  Add ShowRecorder&apos;s other copy, on the device or the drive. A Take whose copy has Gaps plays
                  from the other one.
                </p>
                <div className="panel panel--shot">
                  <Screenshot shot={GUIDE_SHOTS.folderPicker} />
                </div>
              </article>
            </div>
          </div>
        </section>

        {/* The Mixer (the dark band, on the inverse ground): the switch, Restore, and every Mixer by name. */}
        <section className="section ground-inverse" id="mixers" aria-labelledby="mixers-h">
          <div className="wrap">
            <div className="grid grid--top">
              <div className="span-5 stack-6">
                <h2 id="mixers-h">Switches the Mixer&apos;s inputs to USB, then puts them back</h2>
                <p className="t-lead">
                  Press Play and the app asks which channels to switch to USB. When you&apos;re done, Restore puts
                  them back the way they were, and it is offered again if the app was closed in between.
                </p>
                <ul className="rows mixer-rows">
                  <li>
                    <span className="rows__name">X Air (XR18 and MR18)</span>
                    <p>Switched for you. Run on a real XR18, from an iPhone and from a Mac, and on a real MR18.</p>
                  </li>
                  <li>
                    <span className="rows__name">X32 and M32</span>
                    <p>In the iPhone and iPad beta: switched in blocks of 8 inputs. Not yet run on a real desk.</p>
                  </li>
                  <li>
                    <span className="rows__name">Other Mixers</span>
                    <p>The app shows a hand-set list: which channels to set to USB on the Mixer. Switch them yourself, then play.</p>
                  </li>
                </ul>
              </div>
              <div className="frame frame--split frame--pair span-6 start-7">
                <Screenshot shot={SHOTS.switchToUsb} />
                <Screenshot shot={SHOTS.restore} />
              </div>
            </div>
          </div>
        </section>

        {/* Prep (two cards): Preview on the phone, and the mini player. */}
        <section className="section" id="prep" aria-labelledby="prep-h">
          <div className="wrap">
            <div className="section-head">
              <h2 id="prep-h">
                Prep before you get to the Mixer. <span className="muted">Then plug in and soundcheck for real.</span>
              </h2>
            </div>
            <div className="grid">
              <article className="card card--row card--open span-6 m-nolift">
                <h3>Preview the Stems on the phone speaker</h3>
                <p>
                  Preview mixes every Stem to stereo on the phone&apos;s speaker or your headphones. Learn the songs
                  and find your Markers on the way to the gig.
                </p>
                <div className="panel panel--shot">
                  <Screenshot shot={SHOTS.preview} />
                </div>
              </article>
              <article className="card card--row card--open span-6 m-nolift">
                <h3>The mini player in the app</h3>
                <p>
                  Browse your Takes and folders while one plays. The bar at the foot shows what plays, with Play and
                  Pause, and a tap opens the player again.
                </p>
                <div className="panel panel--shot">
                  <Screenshot shot={SHOTS.heroPhone} />
                </div>
              </article>
            </div>
          </div>
        </section>

        {/* Short answers to what people ask about the app (lib/questions.ts), in two columns; two screens on a phone. */}
        <section className="section questions" id="questions" aria-labelledby="questions-title">
          <div className="wrap">
            <div className="section-head section-head--row">
              <div>
                <h2 id="questions-title">Questions</h2>
                <p>More answers are on the support page, with a chat to the developer.</p>
              </div>
              <a className="link" href="/support">
                Read the support answers
              </a>
            </div>
            <div className="grid grid--top">
              {[faq.slice(0, 3), faq.slice(3)].map((column, i) => (
                <div className={`faq span-6${i ? " start-7" : ""}`} key={i}>
                  {column.map((f) => (
                    <div className="faq__item" key={f.q}>
                      <h3>{f.q}</h3>
                      <p>{f.a}</p>
                    </div>
                  ))}
                </div>
              ))}
            </div>
          </div>
        </section>

        {/* Two screens: the email sign-up for beta news beside the player on iPad; then what this site does with
            your information (the email list among it). */}
        <section className="section g2" id="beta" aria-labelledby="beta-title">
          <div className="wrap">
            <div className="grid grid--top">
              <div className="span-5 stack-6">
                <h2 id="beta-title">Beta news about the app</h2>
                <p className="t-lead">Not on TestFlight yet? Leave your email for news of the beta.</p>
                <BetaSignup />
              </div>
              <div className="frame frame--split frame--shot frame--ipad span-6 start-7">
                <Screenshot shot={SHOTS.ipadPlayer} />
              </div>
            </div>
            <div className="grid grid--top" id="privacy">
              <div className="span-5 stack-6">
                <h3 className="privacy-h" id="privacy-title">
                  Privacy
                </h3>
                <p>
                  The <a className="link-inline" href="/privacy">privacy page</a> has the details, and what the app
                  itself does with your information.
                </p>
              </div>
              <div className="faq span-6 start-7">
                <div className="faq__item">
                  <h4>Visit counts</h4>
                  <p>{SITE_VISITS}</p>
                </div>
                <div className="faq__item">
                  <h4>The beta list</h4>
                  <p>{SITE_BETA_LIST}</p>
                </div>
                <div className="faq__item">
                  <h4>Support chat</h4>
                  <p>{SITE_CHAT}</p>
                </div>
              </div>
            </div>
          </div>
        </section>
      </main>

      <SiteFooter campaign="landing" home />
    </>
  );
}

// One screen in the hero's collage: a picture of the app, set in the collage by percent (the kit's .ly-piece).
function Piece({ src, style }: { src: string; style: React.CSSProperties }) {
  return (
    <div className="ly-piece pc-shot" style={style}>
      {/* eslint-disable-next-line @next/next/no-img-element */}
      <img src={src} alt="" loading="eager" />
    </div>
  );
}
