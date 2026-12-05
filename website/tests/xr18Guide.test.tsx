import Xr18Page, { metadata } from "@/app/virtual-soundcheck/xr18/page";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { plain } from "@/lib/guide";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/xr18: the one Mixer family SoundcheckPlayer switches by itself today, and the only Mixer it has
// been run on (an XR18, from an iPhone and from a Mac; Eric, 2026-12-03). The MR18 is switched the same way but has
// not been run, and neither has an iPad.

const page = describeGuide({ guide: XR18_GUIDE, page: <Xr18Page />, metadata, campaign: "virtual-soundcheck-xr18" });

describe("the XR18 and MR18 guide's facts", () => {
  it("lives at /virtual-soundcheck/xr18 and names both Mixers", () => {
    expect(XR18_GUIDE.path).toBe("/virtual-soundcheck/xr18");
    expect(XR18_GUIDE.title).toMatch(/XR18 and MR18/);
  });

  it("says what was run on real hardware, and that the MR18 and the iPad were not", () => {
    expect(page.text).toContain("It has been tested on a real XR18, from an iPhone and from a Mac.");
    expect(page.text).toMatch(/MR18[^.]*has not been tested on real hardware yet\./);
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
});
