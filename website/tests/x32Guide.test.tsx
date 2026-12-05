import X32Page, { metadata } from "@/app/virtual-soundcheck/x32/page";
import { plain } from "@/lib/guide";
import { X32_GUIDE } from "@/lib/guides/x32";
import { GUIDES_BY_MIXER } from "@/lib/virtualSoundcheck";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/x32 (Eric, 2026-12-05: publish now). Today the app shows a hand-set list of the channels to put
// on the desk's card. Switching an X32 or M32 is in the beta only (X32SwitchAvailability: Debug and TestFlight builds,
// #104) and has not been run on a real desk, only against fakes and the simulator scene. A TestFlight build is told
// apart by its receipt, on iOS only (TestFlightBuild.isThisBuild is false on a Mac), so the beta switches an X32 only
// on an iPhone or iPad.

const page = describeGuide({ guide: X32_GUIDE, page: <X32Page />, metadata, campaign: "virtual-soundcheck-x32" });
const sentences = page.text.split(/(?<=[.?:])\s+/);

describe("the X32 and M32 guide's facts", () => {
  it("lives at /virtual-soundcheck/x32, names both desks and is listed on the main guide", () => {
    expect(X32_GUIDE.path).toBe("/virtual-soundcheck/x32");
    expect(X32_GUIDE.title).toMatch(/X32 and M32/);
    expect(GUIDES_BY_MIXER.map((g) => g.href)).toContain("/virtual-soundcheck/x32");
    expect(GUIDES_BY_MIXER.find((g) => g.href === "/virtual-soundcheck/x32")?.note).toMatch(/in the iPhone and iPad beta/);
  });

  it("leads with the hand-set list, set on the desk by hand", () => {
    const steps = X32_GUIDE.howTo.steps.map((s) => plain(s.text)).join(" ");
    expect(steps).toContain('"Set these to USB on the mixer"');
    expect(steps).toMatch(/Card 1-8, Card 9-16/);
    expect(steps).toMatch(/Setup > Card/);
    expect(X32_GUIDE.lead).toMatch(/hand-set list/);
  });

  it("says switching is in the beta and has not been run on a real desk, every time it comes up", () => {
    expect(page.text).toMatch(/has not been run on a real X32 or M32 yet/);
    // Each statement about switching, not the questions that ask about it (their answers are statements too).
    const statements = sentences.filter((s) => !s.endsWith("?"));
    for (const sentence of statements.filter((s) => /switch(es|ing)? (an X32|it|the desk)|can switch/i.test(s))) {
      expect(sentence, sentence).toMatch(/in the iPhone and iPad beta|not been run|hand-set|nothing|yourself|blocks of 8/i);
    }
    // The app's own words for the X32 question (SwitchWording.detail) and the beta's Settings heading.
    expect(page.text).toContain(
      '"This mixer switches its inputs in blocks of 8. Every channel named here switches, also the ones nothing plays on, and takes USB instead of its input until you press Restore."',
    );
    expect(page.text).toContain('"Mixer (XR18, MR18; X32 and M32 in testing)"');
    expect(page.text).not.toMatch(/X32[^.]*has been (tested|run)|M32[^.]*has been (tested|run)/);
  });

  it("says the switching beta is the iPhone and iPad beta, never the Mac's, every time the beta comes up", () => {
    // The page's guide body: from the H1 on, so the header's "Get the beta" button is left out.
    const body = page.text.slice(page.text.indexOf(X32_GUIDE.title));
    const beta = body.split(/(?<=[.?:])\s+/).filter((s) => /\bbeta\b/i.test(s) && /switch|X32|M32/i.test(s));
    expect(beta.length).toBeGreaterThan(3);
    for (const sentence of beta) expect(sentence, sentence).toMatch(/iPhone and iPad beta/);
    expect(X32_GUIDE.after?.find((a) => a.id === "beta")?.heading).toMatch(/iPhone and iPad beta/);
    expect(page.text).toMatch(/On a Mac, the beta shows the hand-set list/);
  });

  it("says in the settings answer that switching has not been run on a real desk", () => {
    expect(X32_GUIDE.faq.find((q) => q.id === "settings")?.answer).toMatch(/not been run on a real desk/);
  });

  it("credits the DN32-USB's 32 x 32 to a listed source", () => {
    expect(X32_GUIDE.sources.find((s) => s.href.includes("M32_M_EN.pdf"))?.covers).toMatch(/DN32-USB/);
  });

  it("says the desk needs a USB card, and that an iPhone with the card is not documented or confirmed", () => {
    expect(page.text).toMatch(/X-USB or X-LIVE/);
    expect(page.text).toMatch(/DN32-USB or DN32-LIVE/);
    expect(page.text).toMatch(/neither Behringer nor Midas documents iPhone or iPad audio from these cards/i);
  });

  it("links ShowRecorder's X32 and M32 recording guides, tagged", () => {
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/x32?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-x32",
    );
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/m32?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-x32",
    );
  });

  it("cites Behringer's and Midas's documents", () => {
    const hrefs = X32_GUIDE.sources.map((s) => s.href);
    expect(hrefs.some((h) => h.includes("8849399545886.pdf"))).toBe(true);
    expect(hrefs.some((h) => h.includes("M32_M_EN.pdf"))).toBe(true);
  });
});
