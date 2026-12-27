import Xr18Page, { metadata } from "@/app/virtual-soundcheck/xr18/page";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { plain } from "@/lib/guide";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/xr18: the one Mixer family SoundcheckPlayer switches by itself today, and the only Mixer it has
// been run on (an XR18, from an iPhone and from a Mac; Eric, 2026-12-03, and an MR18; Eric, 2026-12-20, with no record
// of which device played into it). Nothing has been run from an iPad.

const page = describeGuide({ guide: XR18_GUIDE, page: <Xr18Page />, metadata, campaign: "virtual-soundcheck-xr18" });

describe("the XR18 and MR18 guide's facts", () => {
  it("lives at /virtual-soundcheck/xr18 and names both Mixers", () => {
    expect(XR18_GUIDE.path).toBe("/virtual-soundcheck/xr18");
    expect(XR18_GUIDE.title).toMatch(/XR18 and MR18/);
  });

  it("says what was run on real hardware: the XR18, the MR18, and that the iPad was not", () => {
    expect(page.text).toContain("It has been tested on a real XR18, from an iPhone and from a Mac, and on a real MR18.");
    expect(page.text).not.toMatch(/MR18[^.]*has not been tested/);
    expect(page.text).toMatch(/Playing from an iPad has not been confirmed on real hardware yet\./);
  });

  it("keeps the steps the main guide had for the XR18, in the app's own words", () => {
    const names = XR18_GUIDE.howTo.steps.map((s) => s.name);
    expect(names).toEqual([
      "Get your multitrack.",
      "Choose the folder.",
      "Pick a Take or a Folder of Stems.",
      "Set up the Mixer.",
      "Connect to the Mixer's USB port.",
      "Press Play.",
      "Mix.",
      "Restore.",
    ]);
    const all = XR18_GUIDE.howTo.steps.map((s) => plain(s.text)).join(" ");
    expect(all).toContain('"X-Air mixer (XR18, MR18)"');
    expect(all).toContain('"Find mixers"');
    expect(all).toContain('"Those channels will play the Stems instead of their inputs until you press Restore. Restore shows whenever playback is paused or stopped."');
    expect(all).toContain('"Switch and play", "Play without switching" or "Cancel"');
    expect(all).toMatch(/SoundcheckPlayer never changes preamp gain\./);
    expect(all).toMatch(/18 x 18/);
  });

  it("links the matching ShowRecorder recording guide, tagged", () => {
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/xr18?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-xr18",
    );
  });

  it("cites Behringer's and Midas's manuals for the Mixer-side facts", () => {
    const hrefs = XR18_GUIDE.sources.map((s) => s.href);
    expect(hrefs.some((h) => h.includes("M_BE_0605-AAA_X-AIR_EN.pdf"))).toBe(true);
    expect(hrefs.some((h) => h.includes("M_MI_0605-AAF_MR18-MR12_EN.pdf"))).toBe(true);
  });

  it("names the switch by hand, in X AIR Edit, as the manual does", () => {
    expect(page.text).toMatch(/In X AIR Edit, a channel's USB button/);
    expect(page.text).toMatch(/Set these to USB on the mixer/);
  });

  // Behringer's manual: "the X18 and XR18 feature an 18x18 USB audio/MIDI interface, and the XR12 and XR16 allow
  // 2-track stereo recording" to a flash drive (ShowRecorder docs/research/mixer-recording/xr12-xr16-mr12.md).
  it("answers the XR12 and XR16 question: no, they have no USB audio interface", () => {
    const entry = XR18_GUIDE.faq.find((e) => e.id === "xr12-xr16");
    expect(entry?.question).toBe("Can I do a virtual soundcheck with an XR12 or XR16?");
    expect(entry?.answer).toMatch(/^No\. The XR12 and XR16 have no USB audio interface/);
    expect(entry?.answer).toMatch(/stereo/);
    expect(entry?.answer).toMatch(/needs an XR18 or MR18\./);
    expect(page.hrefs).toContain(
      "https://showrecorder.app/guides/record/xr12-xr16-mr12?utm_source=soundcheckplayer&utm_campaign=virtual-soundcheck-xr18",
    );
    // The answer stands on the manual already cited for this page.
    expect(XR18_GUIDE.sources[0].covers).toMatch(/the XR12 and XR16 have no USB audio interface/);
  });

  it("says the MR18 was tested, without a device, and the iPad is unconfirmed", () => {
    expect(XR18_GUIDE.faq.find((e) => e.id === "mr18")?.answer).toMatch(/it has been tested on a real MR18\./);
    expect(XR18_GUIDE.faq.find((e) => e.id === "ipad")?.answer).toMatch(/iPad has not been confirmed on real hardware yet/);
  });
});
