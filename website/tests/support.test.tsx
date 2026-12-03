import SupportPage, { metadata } from "@/app/support/page";
import { FAQ } from "@/lib/faq";
import { bubbleVisible } from "@/lib/chat";
import { CONTACT_EMAIL, SUPPORT_CONTACT_URL } from "@/lib/site";
import { expectNoInventedClaims, renderPage } from "./render";

// /support is the app's support address for the App Store. Its FAQ says only what the app does today. Real-hardware
// testing so far (Eric, 2026-12-03): the XR18 only, from an iPhone and from a Mac. The MR18 and the iPad are not.

const page = renderPage(<SupportPage />);

describe("the support page", () => {
  it("renders with one heading and a question for each FAQ entry", () => {
    expect(page.html.match(/<h1/g)).toHaveLength(1);
    expect(page.main).toMatch(/<h1[^>]*>[^<]*Support[^<]*<\/h1>/);
    expect(FAQ.length).toBeGreaterThanOrEqual(5);
    for (const { question } of FAQ) expect(page.text).toContain(question);
    expect(page.main.match(/<h3/g)).toHaveLength(FAQ.length);
  });

  it("has its own title, description and canonical address", () => {
    expect(metadata.title).toBe("Support - SoundcheckPlayer");
    expect(String(metadata.description).length).toBeLessThanOrEqual(155);
    expect(metadata.alternates?.canonical).toBe("/support");
    expect(metadata.openGraph).toMatchObject({ url: "/support", title: "Support - SoundcheckPlayer" });
  });

  it("answers the questions that have answers today", () => {
    expect(page.text).toMatch(/WAV, AIFF, Apple Lossless, AAC, FLAC and MP3/);
    expect(page.text).toMatch(/X Air/);
    expect(page.text).toMatch(/XR18 (and|or) MR18/);
    expect(page.text).toMatch(/asks before/i);
    expect(page.text).toMatch(/Restore/);
    expect(page.text).toMatch(/hand-set list/i);
    expect(page.text).toMatch(/Preview/);
    expect(page.text).toMatch(/does not record/i);
    expect(page.text).toMatch(/SoundcheckPlayer\.json/);
  });

  it("calls tested only what the owner tested: the XR18, from an iPhone and a Mac, and not the MR18 or the iPad", () => {
    const tested = FAQ.find((entry) => entry.id === "tested")?.answer.join(" ") ?? "";
    expect(tested).toMatch(/tested on real hardware with the XR18, playing from an iPhone and from a Mac\./);
    expect(tested).toMatch(/MR18[^.]*not been tested/);
    expect(tested).toMatch(/iPad[^.]*not been confirmed/);
    for (const sentence of page.text.split(/[.?] /).filter((s) => /iPad/.test(s))) expect(sentence).not.toMatch(/\btested\b/i);
    // Switching exists for the X Air Mixers only. No other mixer is named, and nothing is promised.
    expect(page.text).not.toMatch(/X32|M32|WING|Yamaha|Allen|Soundcraft|PreSonus|Mackie|Zoom/i);
    expect(page.text).not.toMatch(/works with (any|every|all)|all mixers|any mixer|fully tested|guarantee/i);
    expect(page.text).not.toMatch(/coming soon|planned|roadmap|will support|in a future|later version/i);
  });

  it("gives the system versions the app is built for (project.yml)", () => {
    expect(page.text).toMatch(/iOS 26/);
    expect(page.text).toMatch(/iPadOS 26/);
    expect(page.text).toMatch(/macOS 26/);
  });

  it("gives SoundcheckPlayer's own email from the one support constant, then the chat", () => {
    const contact = page.main.match(/<section[^>]*id="contact"[\s\S]*?<\/section>/)?.[0] ?? "";
    expect(contact).toContain(`href="${SUPPORT_CONTACT_URL}"`);
    expect(contact).toContain(`>${CONTACT_EMAIL}</a>`);
    // Email first, then "Chat with us", as on showrecorder.app's /support.
    const button = contact.search(/<button[^>]*>Chat with us<\/button>/);
    expect(button).toBeGreaterThan(contact.indexOf("mailto:"));
    expect(contact).toMatch(/The chat loads only when you press the button\. See the <a href="\/privacy">privacy policy<\/a>\./);
    expect(page.text).not.toMatch(/ShowRecorder support page/);
  });

  it("has no floating chat bubble of its own path, only the button", () => {
    expect(bubbleVisible("/support")).toBe(false);
  });

  it("claims nothing that was not checked: no price, no ratings, no legal claims", () => {
    expectNoInventedClaims(page.text);
  });

  it("has no FAQ structured data of its own (left to the SEO work)", () => {
    expect(page.html).not.toMatch(/FAQPage/);
  });

  it("tags every link to showrecorder.app and never glues one to a word", () => {
    const sr = page.hrefs.filter((h) => h.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(0);
    for (const h of sr) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=support$/);
    expect(page.text).not.toMatch(/https?:\/\//);
  });

  it("has the header, and privacy and support in the footer", () => {
    expect(page.html).toMatch(/<a[^>]*href="\/#beta"[^>]*>Get the beta<\/a>/);
    expect(page.footer).toMatch(/href="\/privacy"[^>]*>Privacy</);
    expect(page.footer).toMatch(/href="\/support"[^>]*>Support</);
  });
});
