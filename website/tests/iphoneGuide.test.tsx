import IphonePage, { metadata } from "@/app/virtual-soundcheck/iphone/page";
import { IPHONE_GUIDE } from "@/lib/guides/iphone";
import { questions } from "@/lib/questions";
import { GUIDES_BY_MIXER } from "@/lib/virtualSoundcheck";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/iphone: a virtual soundcheck from an iPhone, with no laptop (Eric, 2026-12-05). Tested: the XR18
// from an iPhone and from a Mac, and an MR18 (Eric, 2026-12-20; which device played into it is unknown). The iPad is
// named, never as tested.

const page = describeGuide({ guide: IPHONE_GUIDE, page: <IphonePage />, metadata, campaign: "virtual-soundcheck-iphone" });

describe("the iPhone guide's facts", () => {
  it("lives at /virtual-soundcheck/iphone, says iPhone and without a laptop, and is linked from the main guide", () => {
    expect(IPHONE_GUIDE.path).toBe("/virtual-soundcheck/iphone");
    expect(IPHONE_GUIDE.title).toMatch(/iPhone/);
    expect(IPHONE_GUIDE.title).toMatch(/without a laptop/);
    expect(GUIDES_BY_MIXER.map((g) => g.href)).not.toContain("/virtual-soundcheck/iphone");
  });

  it("says what was run on real hardware: an XR18 from an iPhone and from a Mac, and an MR18, not the iPad", () => {
    expect(page.text).toContain("It has been tested on a real XR18, from an iPhone and from a Mac, and on a real MR18.");
    expect(page.text).not.toMatch(/MR18 has not been tested/);
    expect(page.text).toMatch(/Playing from an iPad has not been confirmed on real hardware yet\./);
  });

  it("answers which Mixers in the words the home page already uses", () => {
    const mixers = questions().find((q) => q.q === "Which Mixers does it work with?")?.a ?? "";
    expect(mixers).not.toBe("");
    expect(page.text).toContain(mixers);
  });

  it("covers Preview on the phone and what a phone can't do", () => {
    expect(page.text).toMatch(/Preview mixes every Stem to stereo/);
    expect(page.text).toMatch(/SoundcheckPlayer does one job: it plays\./);
  });

  it("links the main guide's comparison, the guides by Mixer and ShowRecorder, tagged", () => {
    expect(page.hrefs).toContain("/virtual-soundcheck#compare");
    expect(page.hrefs).toContain("/virtual-soundcheck/xr18");
    expect(page.hrefs).toContain("/virtual-soundcheck#guides");
    expect(page.hrefs).toContain("https://showrecorder.app/?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-iphone");
  });

  it("names no iPhone model or connector it can't back", () => {
    expect(page.text).not.toMatch(/Lightning|iPhone \d+|iPhone (Pro|Plus|SE|mini)/);
  });
});
