import { GET } from "@/app/llms.txt/route";
import { llmsTxt } from "@/lib/llms";
import { SUMMARY } from "@/lib/questions";

// /llms.txt (llmstxt.org): the facts an AI assistant quotes about SoundcheckPlayer, on one plain-text page. It may
// say only what the landing page says, so these checks mirror tests/page.test.tsx.

const body = llmsTxt();
const links = [...body.matchAll(/https?:\/\/[^\s)]+/g)].map((m) => m[0]);

describe("llms.txt", () => {
  it("is served as plain text with the same words as llmsTxt()", async () => {
    const res = GET();
    expect(res.headers.get("Content-Type")).toBe("text/plain; charset=utf-8");
    expect(await res.text()).toBe(body);
  });

  it("opens with the name and the one-sentence answer, which leads with virtual soundcheck", () => {
    expect(body.startsWith(`# SoundcheckPlayer\n\n> ${SUMMARY}\n`)).toBe(true);
    expect(SUMMARY).toMatch(/^SoundcheckPlayer is an iPhone, iPad and Mac app for a virtual soundcheck: /);
    expect(SUMMARY).toMatch(/over USB, each Stem on its own channel\.$/);
  });

  it("lists the page and its sections", () => {
    expect(body).toContain("](https://soundcheckplayer.app/)");
    expect(body).toContain("](https://soundcheckplayer.app/#beta)");
    // X32SwitchAvailability is Debug and TestFlight, and only iOS knows it is a TestFlight build.
    expect(body).toMatch(/X32 and M32 virtual soundcheck[^\n]*in the iPhone and iPad beta/);
    expect(body).toContain("](https://soundcheckplayer.app/privacy)");
    expect(body).toContain("](https://soundcheckplayer.app/support)");
  });

  it("says what the page says: what it plays, the two kinds of mixer, preview", () => {
    expect(body).toMatch(/iPhone, iPad and Mac/);
    expect(body).toMatch(/over USB/);
    expect(body).toMatch(/XR18 and MR18/);
    // Eric, 2026-12-03 and 2026-12-20: an XR18 (from an iPhone and a Mac) and an MR18 have been run on real hardware; the iPad has not.
    expect(body).toMatch(/Run on real hardware so far: an XR18, from an iPhone and from a Mac, and an MR18\. The iPad has not been run on real hardware\./);
    expect(body).toMatch(/switches .*to USB/);
    expect(body).toMatch(/Restore/);
    expect(body).toMatch(/hand-set list/);
    expect(body).toMatch(/WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3/);
    expect(body).toMatch(/Folder of Stems/);
    expect(body).toMatch(/Markers/);
    expect(body).toMatch(/phone speaker/);
    expect(body).toMatch(/does not record/);
  });

  it("says it is in testing, with no price, no App Store link and no TestFlight link yet", () => {
    const body = llmsTxt(null);
    const links = [...body.matchAll(/https?:\/\/[^\s)]+/g)].map((m) => m[0]);
    expect(body).toMatch(/in testing/i);
    expect(body).not.toMatch(/\$\d|subscription|free trial|free to download/i);
    expect(body).toMatch(/Price: none has been announced\./);
    expect(links.some((l) => l.includes("apps.apple.com"))).toBe(false);
    expect(body).toMatch(/not on the App Store/);
    expect(links.some((l) => l.includes("testflight.apple.com"))).toBe(false);
  });

  it("gives the public TestFlight link once there is one", () => {
    const withLink = llmsTxt("https://testflight.apple.com/join/abc123");
    expect(withLink).toContain("https://testflight.apple.com/join/abc123");
    expect(withLink).toMatch(/in testing/i);
  });

  it("uses virtual soundcheck as a description, never as the app's name", () => {
    expect(body).not.toMatch(/Virtual Soundcheck/);
    expect(body).toMatch(/virtual soundcheck/);
  });

  it("tags every link to showrecorder.app and ends each link cleanly", () => {
    const sr = links.filter((l) => l.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(0);
    for (const l of sr) expect(l).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=llms$/);
    // A Markdown link closes with ")"; a bare link is followed by a space or a line break, never a word.
    for (const m of body.matchAll(/https?:\/\/[^\s)]+(?=([\s\S]))/g)) expect(m[1]).toMatch(/[)\s]/);
  });

  it("is plain ASCII, since nginx serves text files with no character set", () => {
    expect(body).toMatch(/^[\x09\x0a\x20-\x7e]*$/);
    expect(body).not.toMatch(/!/);
  });

  it("never names the Cambridge-MT test Stems", () => {
    expect(body).not.toMatch(/Scarlett|Maracas|Cabasa|Elec ?Piano|Percussion|Drums/i);
  });
});
