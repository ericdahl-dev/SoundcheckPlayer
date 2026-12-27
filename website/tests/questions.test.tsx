import { renderToStaticMarkup } from "react-dom/server";
import Home from "@/app/page";
import { llmsTxt } from "@/lib/llms";
import { SUMMARY, questions } from "@/lib/questions";

// The Questions block: short answers to what people ask about the app, each one a restatement of what the page
// already says (lib/questions.ts lists the source of each). The page shows these exact strings, and /llms.txt
// repeats them.

const html = renderToStaticMarkup(<Home />);
const unescape = (s: string) => s.replace(/&#x27;|&apos;/g, "'").replace(/&quot;/g, '"').replace(/&amp;/g, "&");
const section = unescape(html.match(/<section[^>]*id="questions"[\s\S]*?<\/section>/)?.[0] ?? "");
const list = questions();
const words = list.map((f) => `${f.q} ${f.a}`).join(" ");

describe("the Questions block", () => {
  it("sits on the page before the sign-up, under its own heading", () => {
    expect(section).toMatch(/<h2[^>]*>Questions<\/h2>/);
    expect(html.indexOf('id="questions"')).toBeLessThan(html.indexOf('id="beta"'));
  });

  it("shows every question as a heading with its answer, word for word", () => {
    expect(list.length).toBeGreaterThanOrEqual(4);
    expect(list.length).toBeLessThanOrEqual(6);
    for (const f of list) {
      expect(section).toContain(`<h3>${f.q}</h3>`);
      expect(section).toContain(`<p>${f.a}</p>`);
    }
  });

  it("opens with what the app is, in the one sentence llms.txt also opens with", () => {
    expect(list[0]).toEqual({ q: "What is SoundcheckPlayer?", a: SUMMARY });
    expect(SUMMARY).toMatch(/app for a virtual soundcheck/);
  });

  it("answers the XR18 and iPhone question with what the page says the app does", () => {
    const f = list.find((x) => /XR18/.test(x.q) && /iPhone/.test(x.q));
    expect(f).toBeDefined();
    expect(f!.a).toMatch(/over USB/);
    expect(f!.a).toMatch(/switches the channels it plays on to USB/);
    expect(f!.a).toMatch(/Restore/);
    expect(f!.a).toMatch(/in testing/);
  });

  it("says SoundcheckPlayer plays and ShowRecorder records", () => {
    const f = list.find((x) => /ShowRecorder and SoundcheckPlayer/.test(x.q));
    expect(f).toBeDefined();
    expect(f!.a).toMatch(/ShowRecorder records/);
    expect(f!.a).toMatch(/does not record/);
  });

  it("keeps the page's formats and its hand-set list", () => {
    expect(words).toMatch(/WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3/);
    expect(words).toMatch(/hand-set list/);
  });

  it("states no price, no App Store, and no mixer or plan beyond the page", () => {
    expect(words).not.toMatch(/\$\d|price|pricing|subscription|free/i);
    expect(words).not.toMatch(/App Store/);
    expect(words).not.toMatch(/WING|planned|coming|soon/i);
    // The X32 and M32 switch is in Debug and TestFlight builds only (X32SwitchAvailability): named only as the beta's.
    for (const sentence of words.split(/(?<=[.?])\s+/).filter((s) => /X32|M32/.test(s))) expect(sentence).toMatch(/In the iPhone and iPad beta/);
  });

  it("says which real hardware it has been run on, and never that it was run on an iPad", () => {
    const f = list.find((x) => /XR18/.test(x.q) && /iPhone/.test(x.q))!;
    // Eric, 2026-12-03: the XR18, from an iPhone and from a Mac. Eric, 2026-12-20: and a real MR18, device unknown.
    expect(f.a).toContain("It has been run on a real XR18, from an iPhone and from a Mac, and on a real MR18.");
    expect(f.a).not.toMatch(/MR18 has not been run/);
    for (const sentence of words.split(/(?<=[.?])\s+/)) {
      if (/\brun on\b|\btested\b/.test(sentence)) expect(sentence).not.toMatch(/iPad/);
    }
  });

  it("states the systems the project targets", () => {
    const get = questions(null).find((x) => /How do I get/.test(x.q))!.a;
    expect(get).toMatch(/iOS 26 or iPadOS 26, or macOS 26 on a Mac/);
  });

  it("uses virtual soundcheck as a description, never as the app's name", () => {
    expect(words).not.toMatch(/Virtual Soundcheck/);
  });

  it("uses plain sentences and never the test Stem names", () => {
    expect(words).not.toMatch(/!|—/);
    expect(words).not.toMatch(/Scarlett|Maracas|Cabasa|Elec ?Piano|Percussion|Drums/i);
  });

  it("points to the sign-up while there is no public TestFlight link, and to TestFlight once there is", () => {
    const get = (url: string | null) => questions(url).find((x) => /How do I get/.test(x.q))!.a;
    expect(get(null)).toMatch(/Leave your email/);
    expect(get("https://testflight.apple.com/join/abc123")).toMatch(/TestFlight/);
    expect(get("https://testflight.apple.com/join/abc123")).not.toMatch(/Leave your email/);
  });

  it("is repeated in llms.txt", () => {
    const body = llmsTxt();
    for (const f of list) {
      expect(body).toContain(`### ${f.q}`);
      expect(body).toContain(f.a);
    }
  });
});
