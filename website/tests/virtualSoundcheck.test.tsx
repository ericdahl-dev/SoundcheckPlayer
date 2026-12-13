import VirtualSoundcheckPage, { metadata } from "@/app/virtual-soundcheck/page";
import sitemap from "@/app/sitemap";
import { llmsTxt } from "@/lib/llms";
import { plain } from "@/lib/guide";
import { IPHONE_GUIDE } from "@/lib/guides/iphone";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import {
  COMPARISON,
  GUIDES_BY_MIXER,
  HOWTO_TITLE,
  LIMITS_SECTION,
  RECORD_SECTION,
  STEPS,
  faqJsonLd,
  howToJsonLd,
  virtualSoundcheckFaq,
} from "@/lib/virtualSoundcheck";
import { GuideStep } from "@/components/GuideStep";
import { renderToStaticMarkup } from "react-dom/server";
import { expectNoInventedClaims, renderPage } from "./render";

// /virtual-soundcheck: a guide for a live-sound engineer. Every fact on it has a source in the app's code or docs
// (listed in lib/virtualSoundcheck.ts). "virtual soundcheck" describes what the app does; it is Yamaha's US trademark
// (reg. 3535630) and never the app's name.

const page = renderPage(<VirtualSoundcheckPage />);
const ldBlocks = [...page.html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) =>
  JSON.parse(m[1]),
);
const howTo = ldBlocks.find((block) => block["@type"] === "HowTo");
const faqPage = ldBlocks.find((block) => block["@type"] === "FAQPage");

describe("the virtual soundcheck guide", () => {
  it("renders, with one H1 that says virtual soundcheck", () => {
    expect(page.html.match(/<h1/g)).toHaveLength(1);
    const h1 = page.main.match(/<h1[^>]*>([\s\S]*?)<\/h1>/)?.[1] ?? "";
    expect(h1).toMatch(/virtual soundcheck/);
  });

  it("has its own title, description and canonical address", () => {
    expect(String(metadata.title)).toMatch(/virtual soundcheck/);
    expect(String(metadata.title)).toMatch(/ - SoundcheckPlayer$/);
    expect(String(metadata.description).length).toBeLessThanOrEqual(155);
    expect(metadata.alternates?.canonical).toBe("/virtual-soundcheck");
    expect(metadata.openGraph).toMatchObject({ url: "/virtual-soundcheck" });
  });

  it("marks up the steps as a HowTo whose text is the text on the page", () => {
    expect(howTo).toEqual(howToJsonLd());
    expect(howTo.step).toHaveLength(STEPS.length);
    STEPS.forEach((step, i) => {
      expect(howTo.step[i]).toMatchObject({ "@type": "HowToStep", position: i + 1, name: step.name, text: plain(step.text) });
      expect(page.text).toContain(step.name);
      expect(page.text).toContain(plain(step.text));
    });
    expect(page.main.match(/<li class="step"/g)).toHaveLength(STEPS.length);
  });

  // A tester on an iPhone thought he could "only select one" file (2026-12-03). The grayed-out files and the Open
  // button are from his report, not a device check, so those words are about the iPhone and iPad picker only. Which
  // folders open is from the app's code (#143, #149, #150): ShowRecorder's folder, one Show or one Take.
  it("says which folder to choose and how the picker works on an iPhone or iPad, in the step and its HowTo data", () => {
    const sentences = [
      "For ShowRecorder on an iPhone, choose On My iPhone › ShowRecorder, its Drive folder, one Show or one Take.",
      'On an iPhone or iPad, go to the folder in the picker, then tap "Open". The files look gray; you don\'t pick them.',
    ];
    const step = STEPS.find((s) => s.name === "Choose the folder.");
    for (const sentence of sentences) {
      expect(step?.text).toContain(sentence);
      expect(page.text).toContain(sentence);
      expect(howTo.step[1].text).toContain(sentence);
    }
    // A Show or a Take opens now, so the step no longer steers away from one.
    expect(step?.text).not.toMatch(/not one Show|whole folder|open the folder in the picker|plays the whole folder/);
  });

  // A step can carry a screenshot, shown under its words. Only "Choose the folder." has one: the picker open in a
  // folder of Stems, files gray and Open at the top (a tester's report, #143). Its title is cut short in the picture,
  // so the alt text doesn't name the folder. No other step shows an empty frame.
  it("shows a step's screenshot under its text, and nothing where a step has none", () => {
    expect(STEPS.filter((step) => step.shot).map((step) => step.name)).toEqual(["Choose the folder."]);
    const steps = page.main.match(/<ol class="steps">[\s\S]*?<\/ol>/)?.[0] ?? "";
    expect(steps.match(/<img/g)).toHaveLength(1);
    expect(steps).toMatch(
      /<img[^>]*src="\/images\/folder-picker-stems-dark\.jpg"[^>]*width="600"[^>]*height="1220"[^>]*alt="The iPhone folder picker open in a folder of Stems: its files, 01 Kick to 10 Click, look gray, and Open is at the top right\."/,
    );
    const shot = { dark: "/images/example-dark.jpg", width: 506, height: 1100, alt: "An example." };
    const withShot = renderToStaticMarkup(<GuideStep step={{ name: "Name.", text: "Text.", shot }} />);
    expect(withShot).toMatch(/<h3>Name\.<\/h3><p>Text\.<\/p><picture class="device device--phone">/);
    expect(withShot).toMatch(/<img[^>]*src="\/images\/example-dark\.jpg"[^>]*width="506"[^>]*height="1100"[^>]*alt="An example\."/);
    expect(renderToStaticMarkup(<GuideStep step={{ name: "Name.", text: "Text." }} />)).toBe(
      '<li class="step"><h3>Name.</h3><p>Text.</p></li>',
    );
  });

  it("marks up the FAQ as an FAQPage whose questions and answers are the text on the page", () => {
    const faq = virtualSoundcheckFaq();
    expect(faqPage).toEqual(faqJsonLd());
    expect(faqPage.mainEntity).toHaveLength(faq.length);
    faq.forEach((entry, i) => {
      expect(faqPage.mainEntity[i]).toEqual({
        "@type": "Question",
        name: entry.question,
        acceptedAnswer: { "@type": "Answer", text: entry.answer },
      });
      expect(page.text).toContain(entry.question);
      expect(page.text).toContain(entry.answer);
    });
  });

  it("escapes the structured data so no text can close its script tag", () => {
    for (const m of page.html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)) {
      expect(m[1]).not.toContain("<");
    }
  });

  it("asks for the beta on the home page until there is a TestFlight link, then sends people to TestFlight", () => {
    const get = (url: string | null) => virtualSoundcheckFaq(url).find((entry) => entry.id === "get");
    expect(get(null)?.answer).toMatch(/in testing/);
    expect(get(null)?.link?.href).toBe("/#beta");
    const withLink = get("https://testflight.apple.com/join/abc123");
    expect(withLink?.link?.href).toBe("https://testflight.apple.com/join/abc123");
    expect(withLink?.answer).toContain(withLink?.link?.text);
    expect(page.hrefs).toContain("https://testflight.apple.com/join/4UMkNjRH");
  });

  it("says what was tested on real hardware and nothing more", () => {
    // Eric, 2026-12-03: the only real-hardware runs are the XR18 from an iPhone and the XR18 from a Mac. The MR18 is
    // supported (the same X Air driver) but has not been run, and neither has an iPad.
    expect(page.text).toMatch(/tested on a real XR18, from an iPhone and from a Mac\./);
    for (const sentence of page.text.split(/(?<=[.?])\s+/).filter((s) => /MR18/.test(s))) {
      if (/\btested\b/i.test(sentence)) expect(sentence).toMatch(/not been tested/);
    }
    const structured = JSON.stringify([faqJsonLd(), howToJsonLd()]);
    expect(structured).not.toMatch(/tested on both|XR18 and MR18, from/);
    // The MR18 question moved to the XR18 and MR18 guide, which owns it; this page still says it in its own words.
    expect(page.mainText).toMatch(/The MR18 has not been tested on real hardware yet/);
    for (const sentence of page.text.split(/[.?] /).filter((s) => /iPad/.test(s))) expect(sentence).not.toMatch(/\btested\b/i);
    // Other Mixers appear only as links to their own guides (Eric, 2026-12-05: the WING guide, hand-set list only).
    expect(page.text).not.toMatch(/Allen|Soundcraft|PreSonus|Mackie/i);
    for (const sentence of page.mainText.split(/(?<=[.?])\s+/).filter((s) => /WING/.test(s))) {
      expect(sentence).toMatch(/WING: the hand-set list/);
    }
    // The X32 and M32 appear only in the footer's trademark line, as the beta build's (X32SwitchAvailability), and in
    // where to record on the desk (a Local block on the card out), which says nothing about the app.
    for (const sentence of page.mainText.split(/(?<=[.?)])\s+/).filter((s) => /X32|M32/.test(s))) {
      expect(sentence).toMatch(/trademarks of their owners|in testing|in the iPhone and iPad beta|a Local block on the card out\./);
    }
    expect(page.text).not.toMatch(/coming soon|planned|roadmap|will support|in a future|later version/i);
  });

  // Eric, 2026-12-05: /virtual-soundcheck is the guide for any Mixer, and the XR18 steps moved to their own page.
  it("is the guide for any Mixer: the hand-set list, the switch on an XR18 or MR18, and a list of guides by Mixer", () => {
    expect(HOWTO_TITLE).toBe("How to do one with any Mixer");
    const all = STEPS.map((s) => plain(s.text)).join(" ");
    expect(all).toContain('"Set these to USB on the mixer"');
    expect(all).toMatch(/hand-set list/);
    expect(all).toMatch(/On an XR18 or MR18/);
    expect(all).toMatch(/set the channels back to their inputs yourself/);
    expect(page.main).toMatch(/<h2 id="guides">Guides by Mixer<\/h2>/);
    expect(page.hrefs).toContain("/virtual-soundcheck/xr18");
    for (const guide of GUIDES_BY_MIXER) expect(page.hrefs).toContain(guide.href);
    // The iPhone guide is not a Mixer's, so it is linked from the laptop comparison instead.
    expect(page.hrefs).toContain("/virtual-soundcheck/iphone");
    // The anchors other sites link to still exist.
    for (const id of ["what", "how", "source", "compare", "questions"]) expect(page.main).toContain(`id="${id}"`);
  });

  it("compares a laptop with a phone fairly, in an accessible table", () => {
    expect(COMPARISON.length).toBeGreaterThanOrEqual(4);
    const table = page.main.match(/<table[\s\S]*?<\/table>/)?.[0] ?? "";
    expect(table).toMatch(/<caption/);
    expect(table.match(/<th scope="col"/g)).toHaveLength(2);
    expect(table.match(/<th scope="row"/g)).toHaveLength(COMPARISON.length);
    expect(page.text).toMatch(/no recording, editing, plugins, looping or mixing/i);
    expect(page.text).toMatch(/not on the App Store/);
  });

  // The search description leads with what a virtual soundcheck is, and carries the two-word spelling people also
  // search for ("virtual sound check", Search Console, 2026-12-12).
  it("describes the page for search, with the two-word spelling once", () => {
    expect(metadata.description).toBe(
      "A virtual soundcheck (or virtual sound check) plays a show's multitrack back into the same Mixer, each track on its own channel. Step by step, any Mixer.",
    );
    expect(String(metadata.description).length).toBeLessThanOrEqual(155);
    expect(String(metadata.title)).not.toMatch(/sound check/);
    expect(page.mainText.match(/virtual sound check/g)).toHaveLength(1);
    const lead = page.main.match(/<p class="t-lead">([\s\S]*?)<\/p>/)?.[1] ?? "";
    expect(lead).toMatch(/virtual sound check/);
  });

  // What the search results answer and the page didn't: the tap point to record from. The facts are ShowRecorder's
  // (its research files and its pre-or-post-fader guide): the earliest tap; on an XR18 the Input tap on each USB send
  // (seen on a real XR18); on an X32 a Local block on the card out (Behringer's manual).
  it("says what to record for a virtual soundcheck, and links ShowRecorder's tap point guide", () => {
    expect(RECORD_SECTION.heading).toBe("What to record for a virtual soundcheck");
    expect(page.main).toContain(`<h2 id="${RECORD_SECTION.id}">${RECORD_SECTION.heading}</h2>`);
    const text = RECORD_SECTION.paragraphs.map(plain).join(" ");
    expect(text).toMatch(/earliest tap/);
    expect(text).toMatch(/On an XR18, that is the Input tap on each USB send/);
    expect(text).toMatch(/on an X32, a Local block on the card out/);
    expect(text).toMatch(/preamp gain/);
    for (const p of RECORD_SECTION.paragraphs) expect(page.mainText).toContain(plain(p));
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/pre-or-post-fader?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck",
    );
  });

  it("says what a virtual soundcheck can't do, as general advice", () => {
    expect(LIMITS_SECTION.heading).toBe("What a virtual soundcheck can't do");
    expect(page.main).toContain(`<h2 id="${LIMITS_SECTION.id}">What a virtual soundcheck can&#x27;t do</h2>`);
    const text = LIMITS_SECTION.paragraphs.join(" ");
    expect(text).toMatch(/real soundcheck/);
    expect(text).not.toMatch(/SoundcheckPlayer/);
    for (const p of LIMITS_SECTION.paragraphs) expect(page.mainText).toContain(p);
  });

  // The XR18, MR18, settings and no-laptop questions belong to the XR18 and iPhone guides; this page links to them
  // and keeps questions of its own.
  it("leaves the XR18 and iPhone guides' questions to them, and links to both from its questions", () => {
    const faq = virtualSoundcheckFaq();
    const ids = faq.map((e) => e.id);
    for (const id of ["xr18", "laptop", "mr18", "settings"]) expect(ids).not.toContain(id);
    const theirs = new Set([...XR18_GUIDE.faq, ...IPHONE_GUIDE.faq].filter((e) => e.id !== "get").map((e) => e.question));
    for (const entry of faq) expect(theirs.has(entry.question)).toBe(false);
    expect(faq.map((e) => e.question)).toEqual(
      expect.arrayContaining(["What should I record for a virtual soundcheck?", "Does a virtual soundcheck replace a real soundcheck?"]),
    );
    const questionsSection = page.main.match(/<section[^>]*aria-labelledby="questions"[\s\S]*?<\/section>/)?.[0] ?? "";
    expect(questionsSection).toContain('href="/virtual-soundcheck/xr18"');
    expect(questionsSection).toContain('href="/virtual-soundcheck/iphone"');
  });

  it("has the trademark disclaimer", () => {
    expect(page.text).toMatch(/"virtual soundcheck" is used here only to describe playing a recording back through a Mixer/);
    expect(page.text).toMatch(/SoundcheckPlayer is not affiliated with Yamaha/);
  });

  it("tags every link to showrecorder.app with this page's campaign", () => {
    const sr = page.hrefs.filter((h) => h.includes("showrecorder.app"));
    expect(sr).toContain("https://showrecorder.app/?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck");
    for (const h of sr) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck$/);
    expect(page.hrefs.some((h) => h.includes("apps.apple.com"))).toBe(false);
    expect(page.text).not.toMatch(/https?:\/\//);
  });

  it("claims nothing that was not checked: no price, no ratings, no legal claims", () => {
    expectNoInventedClaims(page.text);
  });

  it('writes "virtual soundcheck" in lowercase, with no em dashes or exclamation points', () => {
    expect(page.text).not.toMatch(/Virtual Soundcheck|VIRTUAL SOUNDCHECK/);
    // Only the footer link may start a line with a capital V, as a sentence would.
    expect(page.main).not.toMatch(/Virtual soundcheck/);
    expect(page.text).not.toMatch(/—/);
    expect(page.text).not.toMatch(/!/);
    expect(page.html).not.toMatch(/—/);
  });

  it("is in the sitemap, llms.txt and every page's footer", () => {
    expect(sitemap().map((entry) => entry.url)).toContain("https://soundcheckplayer.app/virtual-soundcheck");
    expect(llmsTxt()).toContain("](https://soundcheckplayer.app/virtual-soundcheck)");
    expect(page.footer).toMatch(/href="\/virtual-soundcheck"[^>]*>Virtual soundcheck guide</);
  });
});
