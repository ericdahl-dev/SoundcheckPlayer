import SupportPage, { SupportView, metadata } from "@/app/support/page";
import { FAQ, supportFaq } from "@/lib/faq";
import { bubbleVisible } from "@/lib/chat";
import { CONTACT_EMAIL, SUPPORT_CONTACT_URL } from "@/lib/site";
import { supportFaqJsonLd } from "@/lib/structuredData";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { CHOOSE_FOLDER_STEP, STEPS } from "@/lib/virtualSoundcheck";
import { MR18_TIED_TO_A_DEVICE } from "./guideChecks";
import { expectNoInventedClaims, renderPage } from "./render";

// /support is the app's support address for the App Store. Its FAQ says only what the app does today. Real-hardware
// testing so far (Eric, 2026-12-03): the XR18, from an iPhone and from a Mac (Eric, 2026-12-03), and an MR18 (Eric, 2026-12-20). The iPad is not.

const page = renderPage(<SupportPage />);

describe("the support page", () => {
  it("renders with one heading and a question for each FAQ entry", () => {
    expect(page.html.match(/<h1/g)).toHaveLength(1);
    expect(page.main).toMatch(/<h1[^>]*>[^<]*Support[^<]*<\/h1>/);
    expect(FAQ.length).toBeGreaterThanOrEqual(5);
    for (const { question } of FAQ) expect(page.text).toContain(question);
    expect(page.main.match(/<h3/g)).toHaveLength(FAQ.length);
  });

  // A title of its own, not "Support - SoundcheckPlayer": Google had found the page but not crawled it (Search
  // Console, 2026-12-12), and the generic title was one reason.
  it("has its own title, description and canonical address", () => {
    const title = "SoundcheckPlayer help: folders, USB switching, Restore";
    expect(metadata.title).toBe(title);
    expect(title.length).toBeLessThanOrEqual(60);
    expect(metadata.description).toBe(
      "Help for the SoundcheckPlayer beta: choosing a folder of Stems, switching an XR18 or MR18 to USB, Restore, the hand-set list, Preview and contact.",
    );
    expect(String(metadata.description).length).toBeLessThanOrEqual(155);
    expect(metadata.alternates?.canonical).toBe("/support");
    expect(metadata.openGraph).toMatchObject({ url: "/support", title });
  });

  // The question testers asked comes first, and the opening says what the page answers rather than that it is short.
  it("leads with the folder question", () => {
    expect(FAQ[0].id).toBe("one-file");
    const intro = page.main.match(/<\/h1>\s*<p>([\s\S]*?)<\/p>/)?.[1] ?? "";
    expect(intro).toMatch(/folder, not a file/);
    expect(intro).toContain('href="#one-file"');
    expect(page.mainText).not.toMatch(/this page is short/);
  });

  // The X32 and M32 are switched in the iPhone and iPad beta (X32SwitchAvailability: Debug and TestFlight builds; a
  // Mac's TestFlight receipt can't be told apart, so only iOS), in blocks of 8, and not yet on a real desk. The
  // home page, the main guide and the X32 guide say so; this answer once said the X Air Mixers only.
  it("says which Mixers the app switches, as the home page and the X32 guide do", () => {
    const tested = FAQ.find((entry) => entry.id === "tested")?.answer.join(" ") ?? "";
    expect(tested).not.toMatch(/X Air Mixers only/);
    expect(tested).toMatch(/XR18 or MR18/);
    expect(tested).toMatch(/X32 or M32[^.]*blocks of 8[^.]*only in the iPhone and iPad beta[^.]*not been run on a real desk yet\./);
    expect(tested).toMatch(/hand-set list/);
  });

  // Answers the guides already give link to them rather than repeating them.
  it("links to the guides for what they cover", () => {
    expect(FAQ.find((e) => e.id === "formats")?.link).toEqual({ text: "Where the multitrack comes from", href: "/virtual-soundcheck#source" });
    expect(FAQ.find((e) => e.id === "x-air")?.link).toEqual({ text: "The XR18 and MR18 guide", href: "/virtual-soundcheck/xr18" });
    expect(page.hrefs).toContain("/virtual-soundcheck#source");
    expect(page.hrefs).toContain("/virtual-soundcheck/xr18");
  });

  // And the guides' steps link here: choosing the folder to "I can only select one file", Restore to "What does
  // Restore do?".
  it("is linked from the guides' folder and Restore steps", () => {
    expect(CHOOSE_FOLDER_STEP.text).toContain("](/support#one-file)");
    expect(XR18_GUIDE.howTo.steps.find((s) => s.name === "Restore.")?.text).toContain("](/support#restore)");
    expect(STEPS.find((s) => s.name === "Put the inputs back.")?.text).toContain("](/support#restore)");
    expect(page.main).toContain('id="one-file"');
    expect(page.main).toContain('id="restore"');
  });

  it("answers the questions that have answers today", () => {
    expect(page.text).toMatch(/WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3/);
    expect(page.text).toMatch(/X Air/);
    expect(page.text).toMatch(/XR18 (and|or) MR18/);
    expect(page.text).toMatch(/asks before/i);
    expect(page.text).toMatch(/Restore/);
    expect(page.text).toMatch(/hand-set list/i);
    expect(page.text).toMatch(/Preview/);
    expect(page.text).toMatch(/does not record/i);
    expect(page.text).toMatch(/SoundcheckPlayer\.json/);
  });

  it("calls tested only what the owner tested: the XR18, from an iPhone and a Mac, and the MR18, never the iPad", () => {
    const tested = FAQ.find((entry) => entry.id === "tested")?.answer.join(" ") ?? "";
    expect(tested).toMatch(/tested on real hardware with the XR18, playing from an iPhone and from a Mac\./);
    expect(tested).toContain("It has also been tested on a real MR18.");
    expect(tested).not.toMatch(/MR18 has not been tested/);
    for (const sentence of tested.split(/(?<=[.?])\s+/).filter((s) => /MR18/.test(s) && /\btested\b/.test(s))) expect(sentence).not.toMatch(MR18_TIED_TO_A_DEVICE);
    expect(tested).toMatch(/iPad[^.]*not been confirmed/);
    for (const sentence of page.text.split(/[.?] /).filter((s) => /iPad/.test(s))) expect(sentence).not.toMatch(/\btested\b/i);
    // Switching exists for the X Air Mixers, and the X32 and M32 in the beta. No other mixer is named, and nothing is promised.
    // The page's own words: the header and footer list every guide by Mixer, the WING's included.
    expect(page.mainText).not.toMatch(/WING|Yamaha|Allen|Soundcraft|PreSonus|Mackie|Zoom/i);
    // The X32 and M32 appear only as the beta build's (X32SwitchAvailability).
    for (const sentence of page.mainText.split(/(?<=[.?)])\s+/).filter((s) => /X32|M32/.test(s))) {
      expect(sentence).toMatch(/trademarks of their owners|in testing|in the iPhone and iPad beta/);
    }
    expect(page.text).not.toMatch(/works with (any|every|all)|all mixers|any mixer|fully tested|guarantee/i);
    expect(page.text).not.toMatch(/coming soon|planned|roadmap|will support|in a future|later version/i);
  });

  // A tester on an iPhone thought he could "only select one" file (2026-12-03): the picker chooses a folder, so files
  // are grayed out. The grayed-out files and the Open button are from his report, not a device check. Which folders
  // open is from the app's code (#143, #149, #150): ShowRecorder's folder, its Shows folder or a Drive folder lists the
  // Shows, one Show lists its Takes, and one Take lists that Take.
  it("says what to do when the picker seems to take only one file, and which folders work", () => {
    const entry = FAQ.find((e) => e.question === "I can only select one file");
    expect(entry).toBeDefined();
    const answer = entry?.answer.join(" ") ?? "";
    expect(answer).toMatch(/You choose a folder, not a file\./);
    expect(answer).toMatch(/On an iPhone or iPad, tap Choose folder, go to the folder, then tap Open at the top\./);
    expect(answer).toMatch(/Files look grayed out in the picker; that's normal\./);
    expect(answer).toContain(
      "For a ShowRecorder recording, any of these works: the ShowRecorder folder under On My iPhone or On My iPad, or its Drive folder; one Show; or one Take.",
    );
    // A Show or a Take opens now, so the answer no longer steers away from one or quotes the old empty-folder note.
    expect(answer).not.toMatch(/not one Show|whole folder|No Stems in|Choose another folder/);
    expect(answer).toMatch(/For Stems from a DAW, choose the folder the audio files are in, or a folder of such folders\./);
    // The first wording sent readers into a Take's folder, which the app does not load.
    expect(answer).not.toMatch(/holds the Take's files|plays the whole folder/);
    expect(answer).not.toMatch(/\btested\b|Mac/);
    for (const paragraph of entry?.answer ?? []) expect(page.text).toContain(paragraph);
    const data = supportFaqJsonLd().mainEntity.find((item) => item.name === "I can only select one file");
    expect(data?.acceptedAnswer.text).toBe(answer);
    expect(page.html).toContain('"name":"I can only select one file"');
  });

  // The public beta is open (TESTFLIGHT_URL in lib/site.ts), so "How do I get it?" sends people to TestFlight, not
  // to an email sign-up for a beta that has already opened. With no link it falls back to the sign-up.
  it("answers How do I get it? with the public TestFlight link, linked in the answer itself", () => {
    const entry = FAQ.find((e) => e.id === "get");
    const answer = entry?.answer.join(" ") ?? "";
    expect(answer).toContain("Join the public beta on TestFlight.");
    expect(answer).not.toMatch(/when the public beta opens|Leave your email/);
    expect(entry?.link).toEqual({ text: "Join the public beta on TestFlight", href: "https://testflight.apple.com/join/4UMkNjRH" });
    const block = page.main.match(/<h3 id="get">[\s\S]*?<\/div>/)?.[0] ?? "";
    expect(block).toMatch(/<a href="https:\/\/testflight\.apple\.com\/join\/4UMkNjRH"[^>]*>Join the public beta on TestFlight<\/a>\./);
    const data = supportFaqJsonLd().mainEntity.find((item) => item.name === "How do I get it?");
    expect(data?.acceptedAnswer.text).toBe(answer);
    const fallback = supportFaq(null).find((e) => e.id === "get");
    expect(fallback?.answer.join(" ")).toMatch(/Leave your email on the home page/);
    expect(fallback?.link).toEqual({ text: "Leave your email on the home page", href: "/#beta" });
  });

  // With the public beta open, the page points one way: the answer's TestFlight link, not also a sign-up line.
  it("says where to get the beta once: no sign-up line while there is a TestFlight link", () => {
    expect(page.text).not.toMatch(/The sign-up for the beta is on the home page/);
    expect(page.hrefs.filter((h) => h === "/#beta")).toHaveLength(0);
    const signupOnly = renderPage(<SupportView testflightUrl={null} />);
    expect(signupOnly.text).toMatch(/The sign-up for the beta is on the home page\./);
    expect(signupOnly.main).not.toContain("testflight.apple.com");
  });

  it("lists CAF with the other formats, as the guide and the home page do", () => {
    const formats = FAQ.find((e) => e.id === "formats")?.answer.join(" ") ?? "";
    expect(formats).toContain("WAV, AIFF, CAF, Apple Lossless, AAC, FLAC and MP3");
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

  // The questions are a real FAQ on the page, so they are marked up as one. The data is built from lib/faq.ts, the
  // same list the page prints, so the two can't say different things.
  it("marks the questions up as FAQPage data, word for word what the page shows", () => {
    const blocks = [...page.html.matchAll(/<script type="application\/ld\+json">([\s\S]*?)<\/script>/g)].map((m) => JSON.parse(m[1]));
    expect(blocks).toHaveLength(1);
    expect(blocks[0]).toEqual(supportFaqJsonLd());
    expect(blocks[0]["@type"]).toBe("FAQPage");
    expect(blocks[0].mainEntity).toHaveLength(FAQ.length);
    for (const [i, entry] of FAQ.entries()) {
      expect(blocks[0].mainEntity[i]).toEqual({
        "@type": "Question",
        name: entry.question,
        acceptedAnswer: { "@type": "Answer", text: entry.answer.join(" ") },
      });
      for (const paragraph of entry.answer) expect(page.text).toContain(paragraph);
    }
  });

  it("states no price, rating or review in that data", () => {
    const data = supportFaqJsonLd();
    expect(JSON.stringify(data)).not.toMatch(/"(offers|price|aggregateRating|review|ratingValue)"/);
    for (const item of data.mainEntity) expectNoInventedClaims(`${item.name} ${item.acceptedAnswer.text}`);
  });

  it("tags every link to showrecorder.app and never glues one to a word", () => {
    const sr = page.hrefs.filter((h) => h.includes("showrecorder.app"));
    expect(sr.length).toBeGreaterThan(0);
    for (const h of sr) expect(h).toMatch(/\?utm_source=soundcheckplayer&utm_campaign=support$/);
    expect(page.text).not.toMatch(/https?:\/\//);
  });

  it("has the header, and privacy and support in the footer", () => {
    expect(page.html).toMatch(/<a[^>]*href="https:\/\/testflight\.apple\.com\/join\/4UMkNjRH"[^>]*>Get the beta<svg/);
    expect(page.footer).toMatch(/href="\/privacy"[^>]*>Privacy</);
    expect(page.footer).toMatch(/href="\/support"[^>]*>Support</);
  });
});
