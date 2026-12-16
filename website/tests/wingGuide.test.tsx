import WingPage, { metadata } from "@/app/virtual-soundcheck/wing/page";
import { plain } from "@/lib/guide";
import { WING_GUIDE } from "@/lib/guides/wing";
import { GUIDES_BY_MIXER } from "@/lib/virtualSoundcheck";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/wing (Eric, 2026-12-05: publish now with the hand-set list only). SoundcheckPlayer does not
// switch a WING (issue #174 is open), so the page promises no switching at all, and nothing on it has been run on a
// WING.

const page = describeGuide({ guide: WING_GUIDE, page: <WingPage />, metadata, campaign: "virtual-soundcheck-wing" });

describe("the WING guide's facts", () => {
  it("says the screen shows OS or DATA in disk mode, and no color the WING's documents don't give", () => {
    expect(page.text).toMatch(/OS or DATA/);
    expect(page.text).not.toMatch(/\bred\b/i);
  });

  it("lives at /virtual-soundcheck/wing and is listed on the main guide as the hand-set list only", () => {
    expect(WING_GUIDE.path).toBe("/virtual-soundcheck/wing");
    expect(WING_GUIDE.title).toMatch(/WING/);
    const entry = GUIDES_BY_MIXER.find((g) => g.href === "/virtual-soundcheck/wing");
    expect(entry?.note).toMatch(/hand-set list/);
    expect(entry?.note).not.toMatch(/beta|switches|switching/);
  });

  it("uses the hand-set list and the WING's own MAIN and ALT inputs", () => {
    const steps = WING_GUIDE.howTo.steps.map((s) => plain(s.text)).join(" ");
    expect(steps).toContain('"Set these to USB on the mixer"');
    expect(steps).toMatch(/ROUTING > CHANNELS/);
    expect(steps).toMatch(/ALT/);
    expect(steps).toMatch(/USB AUDIO/);
    expect(page.text).toMatch(/INPUT SELECT/);
  });

  it("promises no switching and calls nothing tested or run on a WING", () => {
    expect(page.text).toMatch(/SoundcheckPlayer doesn't switch a WING's inputs/);
    expect(page.text).toMatch(/has not been run on a WING/);
    // The page's own words: the header's Guides panel says the X32's switching is in the iPhone and iPad beta.
    expect(page.mainText).not.toMatch(/in the beta|in testing on a WING|switches a WING|will switch|#174/);
    expect(page.text).not.toMatch(/WING[^.]*has been (tested|run)/);
  });

  it("reports what is known about a Mac, iPad and iPhone on a WING, and no more", () => {
    expect(page.text).toMatch(/Behringer names neither the iPhone nor the iPad/);
    expect(page.text).toMatch(/reports from iPad users differ/);
  });

  it("links ShowRecorder's WING recording guide, tagged, and cites Behringer's manual", () => {
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/wing?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-wing",
    );
    expect(WING_GUIDE.sources.some((s) => s.href.includes("User-Manual_WING-series"))).toBe(true);
  });
});
