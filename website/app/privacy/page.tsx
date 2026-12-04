import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { SiteFooter } from "@/components/SiteFooter";
import { SiteHeader } from "@/components/SiteHeader";
import { pageMetadata } from "@/lib/pageMetadata";
import {
  PRIVACY_APP_VERSION,
  PRIVACY_EFFECTIVE,
  PRIVACY_EFFECTIVE_WORDS,
  SITE_BETA_LIST,
  SITE_CHAT,
  SITE_VISITS,
} from "@/lib/privacy";
import { CONTACT_EMAIL, SITE_NAME, SUPPORT_CONTACT_URL } from "@/lib/site";

// /privacy: the app's privacy policy address, and this site's. Two parts, kept apart: the app, then this website.
//
// Rules for this page:
// - The app part says only what was checked in the app's code on 2026-12-03 (v0.11.0, ShowKit 0.3.1): no analytics,
//   crash reporting or tracking code; no internet requests; OSC over UDP 10024 to the Mixer and the Find mixers scan
//   (App/MixerRouting.swift); settings in UserDefaults; SoundcheckPlayer.json (ADR 0001). Check again before
//   changing a sentence, and when the app changes what it does, change this page and PRIVACY_EFFECTIVE with it.
// - The website part shares its words with the home page (lib/privacy.ts).
// - No legal claims: it names no law it complies with. No price.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: "Privacy",
  description:
    "What the SoundcheckPlayer app does with your information (it collects none), and how this website counts visits with PostHog and keeps the beta list.",
  path: "/privacy",
});

export default function PrivacyPage() {
  return (
    <>
      <SiteHeader current="privacy" />
      <main id="main" tabIndex={-1}>
        <div className="doc">
        <section>
          <div className="wrap doc-body">
            <h1>Privacy</h1>
            <p className="doc-note">
              Effective <time dateTime={PRIVACY_EFFECTIVE}>{PRIVACY_EFFECTIVE_WORDS}</time>.
            </p>
            <p>
              This page has two parts: <a href="#app">the {SITE_NAME} app</a>, and{" "}
              <a href="#website">this website</a>, soundcheckplayer.app. They work differently, so they are kept
              apart.
            </p>

            <h2 id="app">The app</h2>
            <p>This part describes {SITE_NAME} for iPhone, iPad and Mac as of version {PRIVACY_APP_VERSION}.</p>

            <h3>It collects nothing</h3>
            <p>
              {SITE_NAME} does not collect any information about you, and it sends nothing to the developer. It has
              no analytics, no crash reporting and no advertising or tracking code. There is no account and nothing
              to sign in to. It does not read or create an advertising ID, a device ID or an install ID.
            </p>

            <h3>It does not use the internet</h3>
            <p>
              The app makes no requests to the internet. Its only use of a network is the local network connection
              to your Mixer.
            </p>

            <h3>Your Mixer, on the local network</h3>
            <p>
              If you set up a Mixer, the app sends it control messages (OSC over UDP, port 10024) at the address you
              set. It uses them to read the Mixer&apos;s inputs and channel names, to switch inputs to USB, and
              to put them back with Restore.
            </p>
            <p>
              Find mixers sends a short query to each address on the network your iPhone, iPad or Mac is on, to see
              which ones answer as a Mixer. This is why you are asked to allow {SITE_NAME} to use the local network. With no Mixer set up, playing sends nothing to the network.
            </p>

            <h3>What it keeps, on the device</h3>
            <p>
              The app keeps its settings on the device only: the folders you chose, the Mixer&apos;s address, a
              Restore that is still waiting, the appearance, the Mac&apos;s audio output and the channels you set for
              your Stems.
            </p>
            <p>
              The channels you set are also saved as a small file named SoundcheckPlayer.json in the folder those
              Stems are in, so they follow the folder to another device. It holds file names and channel numbers. It
              is the only file the app writes into a folder it plays.
            </p>

            <h3>Your audio</h3>
            <p>
              The app reads your audio files from the folders you choose and plays them to your audio interface. It
              does not upload them or send them anywhere. {SITE_NAME} does not record, and it does not ask to use
              the microphone.
            </p>

            <h3>What Apple provides to the developer</h3>
            <p>
              The app is in testing through Apple&apos;s TestFlight. For a TestFlight build, Apple, not the app,
              collects crash reports, usage information and any feedback you choose to send, and shares them with
              the developer. Apple also shares crash and usage information with an app&apos;s developer if you have
              turned on Share With App Developers in your device&apos;s Analytics settings. Apple handles this
              under its own privacy policy.
            </p>

            <h2 id="website">This website</h2>

            <h3>Visit counts</h3>
            <p>{SITE_VISITS}</p>
            <p>
              What is counted: page views, clicks on Get the beta, and sign-up form submissions. With each one,
              PostHog receives what a browser normally sends, such as the page address, the site you came from and
              the kind of browser and device. There are no session recordings, no heatmaps and no automatic capture
              of other clicks. PostHog is a separate company, and the counts are kept on its service in the United
              States.
            </p>

            <h3>The beta list</h3>
            <p>{SITE_BETA_LIST}</p>
            <p>
              The sign-up form sends your email address straight to Buttondown, a separate company that runs the
              list. Buttondown asks you to confirm your address before you are added. Emails come from Eric Dahl,
              the developer, about {SITE_NAME} only. To leave the list, use the unsubscribe link in any email, or
              ask through the contact below.
            </p>

            <h3>Support chat</h3>
            <p>{SITE_CHAT}</p>
            <p>
              Every page has the chat button in the corner, and the support page has a Chat with us button. If you
              would rather not use the chat, email the address below.
            </p>

            <h3>Links to ShowRecorder</h3>
            <p>
              Links from this site to showrecorder.app, the site for the developer&apos;s other app, carry a tag
              that says the visit came from soundcheckplayer.app. That site has its own privacy page.
            </p>

            <h2 id="changes">Changes</h2>
            <p>When this page changes, the effective date at the top changes with it.</p>

            <h2 id="contact">Contact</h2>
            <p>
              Questions about privacy go to Eric Dahl, the developer, at{" "}
              <a href={SUPPORT_CONTACT_URL}>{CONTACT_EMAIL}</a>.
            </p>
          </div>
        </section>
        </div>
      </main>
      <SiteFooter campaign="privacy" />
    </>
  );
}
