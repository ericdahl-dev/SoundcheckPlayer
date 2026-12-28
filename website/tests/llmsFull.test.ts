import { GET } from "@/app/llms-full.txt/route";
import { FAQ } from "@/lib/faq";
import { EXPORT_STEMS_GUIDE } from "@/lib/guides/exportStems";
import { IPHONE_GUIDE } from "@/lib/guides/iphone";
import { WING_GUIDE } from "@/lib/guides/wing";
import { X32_GUIDE } from "@/lib/guides/x32";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { ascii, fullText, llmsFullTxt, llmsTxt } from "@/lib/llms";
import { SUMMARY, questions } from "@/lib/questions";
import { LIMITS_SECTION, RECORD_SECTION, STEPS, virtualSoundcheckFaq } from "@/lib/virtualSoundcheck";

// /llms-full.txt: the facts, the questions and every guide on one plain-text page, as showrecorder.app has (#704 there). It says only what
// the pages say, so these checks take the words from the pages' own data.

const body = llmsFullTxt();
const links = [...body.matchAll(/https?:\/\/[^\s)]+/g)].map((m) => m[0]);
const GUIDES = [XR18_GUIDE, X32_GUIDE, WING_GUIDE, IPHONE_GUIDE, EXPORT_STEMS_GUIDE];

describe("llms-full.txt", () => {
  it("carries the main guide's what-to-record and limits sections, links tagged llms-full", () => {
    for (const section of [RECORD_SECTION, LIMITS_SECTION]) {
      expect(body).toContain(`### ${section.heading}`);
      for (const p of section.paragraphs) expect(body).toContain(fullText(p));
    }
    expect(body).toContain("https://showrecorder.app/guides/record/pre-or-post-fader?utm_source=soundcheckplayer&utm_campaign=llms-full");
  });

  it("is served as plain text with the same words as llmsFullTxt(), and llms.txt points to it", async () => {
    const res = GET();
    expect(res.headers.get("Content-Type")).toBe("text/plain; charset=utf-8");
    expect(await res.text()).toBe(body);
    expect(llmsTxt()).toContain("](https://soundcheckplayer.app/llms-full.txt)");
  });

  // It carries the facts, the Questions, /support's questions and the guides, not every page (no /privacy, and not the
  // home page's other sections), so llms.txt says exactly that.
  it("is described in llms.txt as what it carries, not as every page", () => {
    const line = llmsTxt().split("\n").find((l) => l.includes("/llms-full.txt)"));
    expect(line).toMatch(/the facts, the home page's and Support's questions, and every guide in full/);
    expect(line).not.toMatch(/every page/i);
  });

  it("names every Mixer in llms.txt's trademark line, as the footer does", () => {
    expect(llmsTxt()).toMatch(/X Air, XR18, MR18, X32, M32 and WING are trademarks of their owners/);
  });

  it("opens like llms.txt: the name, the one-sentence answer and the facts", () => {
    expect(body.startsWith(`# SoundcheckPlayer\n\n> ${SUMMARY}\n`)).toBe(true);
    expect(body).toMatch(/Run on real hardware so far: an XR18, from an iPhone and from a Mac, and an MR18\. The iPad has not been run on real hardware\./);
  });

  it("carries the home page's and /support's questions", () => {
    for (const q of questions()) expect(body).toContain(ascii(q.a));
    for (const entry of FAQ) {
      expect(body).toContain(`### ${entry.question}`);
      for (const p of entry.answer) expect(body).toContain(ascii(p));
    }
  });

  it("carries the main guide and every guide by Mixer in full: steps, sections, questions and sources", () => {
    // fullText(): ASCII, with each [words](href) kept as "words (absolute address)".
    for (const step of STEPS) expect(body).toContain(fullText(step.text));
    for (const entry of virtualSoundcheckFaq()) expect(body).toContain(fullText(entry.answer));
    for (const guide of GUIDES) {
      expect(body).toContain(`## ${guide.title}`);
      expect(body).toContain(`https://soundcheckplayer.app${guide.path}`);
      for (const step of guide.howTo.steps) expect(body).toContain(`${step.name} ${fullText(step.text)}`);
      for (const s of [...guide.before, ...guide.after]) {
        for (const p of [...s.paragraphs, ...(s.bullets ?? [])]) expect(body).toContain(fullText(p));
      }
      for (const entry of guide.faq) expect(body).toContain(fullText(entry.answer));
      for (const source of guide.sources) {
        if (!source.href.includes("showrecorder.app")) expect(body).toContain(source.href);
      }
    }
  });

  it("keeps the links of the guides' text, as absolute addresses", () => {
    expect(body).toContain("XR18 and MR18 guide (https://soundcheckplayer.app/virtual-soundcheck/xr18)");
    expect(body).not.toMatch(/\]\(/);
    expect(body).not.toMatch(/\(\/virtual-soundcheck/);
  });

  it("tags every link to showrecorder.app with llms-full and ends each link cleanly", () => {
    const sr = links.filter((l) => l.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(3);
    for (const l of sr) expect(l).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=llms-full$/);
    for (const m of body.matchAll(/https?:\/\/[^\s)]+(?=([\s\S]))/g)) expect(m[1]).toMatch(/[)\s]/);
  });

  it("is plain ASCII with no exclamation points, since nginx serves text files with no character set", () => {
    expect(body).toMatch(/^[\x09\x0a\x20-\x7e]*$/);
    expect(body).not.toMatch(/!/);
    expect(ascii("On My iPhone › ShowRecorder")).toBe("On My iPhone > ShowRecorder");
  });

  it("uses virtual soundcheck as a description, carries the trademark notes, and names no test Stems", () => {
    expect(body).not.toMatch(/Virtual Soundcheck|VIRTUAL SOUNDCHECK/);
    expect(body).toMatch(/is not affiliated with Yamaha/);
    expect(body).toMatch(/not affiliated with or endorsed by Behringer, Midas, Klark Teknik or Music Tribe/);
    expect(body).not.toMatch(/Scarlett|Maracas|Cabasa|Elec ?Piano|Percussion|Drums/i);
    expect(body).not.toMatch(/\$\d|subscription|free trial|apps\.apple\.com/i);
  });
});
