import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import path from "node:path";
import ExportStemsPage, { metadata } from "@/app/virtual-soundcheck/export-stems-from-daw/page";
import VirtualSoundcheckPage from "@/app/virtual-soundcheck/page";
import SupportPage from "@/app/support/page";
import { EXPORT_STEMS_GUIDE } from "@/lib/guides/exportStems";
import { GUIDE_PAGES } from "@/lib/guideLinks";
import { llmsFullTxt, llmsTxt } from "@/lib/llms";
import { renderPage } from "./render";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/export-stems-from-daw: exporting Stems from a DAW for a virtual soundcheck. The app's side is
// read from the Swift code; the DAW steps are from each maker's documentation (listed under Sources). We haven't
// tried these exports with the app, so the page says so once and claims no test.

const page = describeGuide({
  guide: EXPORT_STEMS_GUIDE,
  page: <ExportStemsPage />,
  metadata,
  campaign: "virtual-soundcheck-export-stems",
});

const REPO = path.resolve(__dirname, "..", "..");
const swift = (file: string) => readFileSync(path.join(REPO, "Packages/SoundcheckKit/Sources/StemFolder", file), "utf8");
const inApp = (phrase: string) => {
  try {
    execFileSync("git", ["grep", "-q", "-F", phrase, "--", "App", "Packages/SoundcheckKit/Sources"], { cwd: REPO });
    return true;
  } catch {
    return false;
  }
};

describe("the export Stems guide's facts", () => {
  it("lives under /virtual-soundcheck, so its breadcrumbs and the Guides menu are right, and is in the Guides menu", () => {
    expect(EXPORT_STEMS_GUIDE.path).toBe("/virtual-soundcheck/export-stems-from-daw");
    expect(GUIDE_PAGES.map((g) => g.href)).toContain(EXPORT_STEMS_GUIDE.path);
  });

  it("lists the file extensions the app reads, the same set as StemFolderScan.audioExtensions", () => {
    const set = swift("StemFolderScan.swift").match(/audioExtensions: Set<String> = \[([^\]]+)\]/)?.[1] ?? "";
    const extensions = [...set.matchAll(/"(\w+)"/g)].map((m) => m[1]);
    expect(extensions.length).toBeGreaterThan(5);
    for (const ext of extensions) expect(page.text).toContain(`.${ext}`);
  });

  it("says the channel numbers run from 1 to the app's channel limit", () => {
    const limit = swift("ChannelRules.swift").match(/defaultChannelLimit = (\d+)/)?.[1];
    expect(limit).toBe("32");
    expect(page.mainText).toContain(`from 1 to ${limit}`);
  });

  it("explains the rules the code has: stereo takes two channels, track-number order, duplicates, unnumbered files", () => {
    expect(page.mainText).toMatch(/A stereo file takes two channels/);
    expect(page.mainText).toMatch(/treats the numbers as track numbers/);
    expect(page.mainText).toMatch(/same number/);
    expect(page.mainText).toMatch(/no number/);
    expect(page.mainText).toMatch(/Folders further down are not read/);
  });

  it("says every file starts together and a shorter file is padded with silence", () => {
    expect(page.mainText).toMatch(/starts every file together/);
    expect(page.mainText).toMatch(/padded with silence/);
  });

  // A file exported from a later point has its first sample at 0:00, so its audio is early, never late.
  it("says a file exported from a later point plays too early, never late", () => {
    expect(page.mainText).toContain("a file exported from a later point plays too early");
    expect(page.mainText).not.toMatch(/plays late|play late/);
  });

  it("says a stereo file without a number goes to the lowest open pair, and does not say Edit channels shows every move", () => {
    expect(page.mainText).toContain("A stereo file goes to the lowest open pair, such as 3 and 4.");
    expect(page.mainText).toContain('"Edit channels" shows where each file plays, and you can change any of them.');
    expect(page.mainText).not.toMatch(/shows each move/);
  });

  it("links the DAW names near the top, and every in-page link has its target", () => {
    for (const id of ["reaper", "logic", "protools", "folder", "formats", "sources"]) {
      expect(page.main).toContain(`href="#${id}"`);
      expect(page.main).toContain(`id="${id}"`);
    }
  });

  // In-page links land with the heading below the fixed header (the UX review of #238). The rule is for every guide.
  it("gives in-page headings a scroll margin that clears the fixed header", () => {
    const css = readFileSync(path.join(__dirname, "..", "app", "globals.css"), "utf8");
    expect(css).toMatch(/\.doc-body :is\(h2, h3\) \{\s*scroll-margin-top: calc\(var\(--nav\) \+ var\(--s-5\)\);/);
  });

  it("quotes the app's own words, which are in the app", () => {
    for (const phrase of ["Edit channels", "Don't play", "Choose folder", "Where are your Stems?", "Reset to automatic", "Channels"]) {
      expect(inApp(phrase), `app: ${phrase}`).toBe(true);
    }
    expect(page.mainText).toContain('"Edit channels"');
    expect(page.mainText).toContain('"Don\'t play"');
    expect(page.mainText).toContain('"Choose folder"');
  });

  it("gives each DAW its own section, its version and the maker's page as a source", () => {
    for (const id of ["reaper", "logic", "protools"]) expect(page.main).toContain(`id="${id}"`);
    expect(page.mainText).toMatch(/REAPER User Guide, version 7\.86/);
    expect(page.mainText).toMatch(/Logic Pro User Guide for Mac/);
    expect(page.mainText).toMatch(/Pro Tools Reference Guide, version 2026\.4/);
    const hrefs = EXPORT_STEMS_GUIDE.sources.map((s) => s.href);
    expect(hrefs).toContain("https://www.reaper.fm/userguide/ReaperUserGuide786c.pdf");
    expect(hrefs).toContain("https://support.apple.com/guide/logicpro/export-tracks-as-audio-files-lgcpb27f70f9/mac");
    expect(hrefs).toContain("https://resources.avid.com/SupportFiles/PT/Pro_Tools_Reference_Guide_2026.4.pdf");
  });

  it("uses the menu and option names the makers' pages and dialogs use", () => {
    // REAPER, pp. 414-415: the Consolidate Tracks dialog and the Render to File dialog.
    for (const name of ["Consolidate/Export Tracks", "Consolidated filename", "$tracknumber-$track-consolidated", "Ignore silence shorter than", "Update project with consolidated files", "Process", "Stems (selected tracks)", "Custom time range", "Tracks with only mono media to mono files"]) {
      expect(page.mainText, name).toContain(name);
    }
    // Logic Pro: Apple's page.
    for (const name of ["File > Export > All Tracks as Audio Files", "Bypass Effect Plug-ins", "Include Volume/Pan Automation", "Include Audio Tail", "Track Name"]) {
      expect(page.mainText, name).toContain(name);
    }
    // Pro Tools: Bounce Track and its dialog, p. 1373.
    for (const name of ["Track > Bounce", "Track Bounce", "WAV (BWF)", "Interleaved", "Render Volume Automation", "Render Pan Automation", "Pad To Frame Boundary", "Name Prefix", "File Destination"]) {
      expect(page.mainText, name).toContain(name);
    }
    // The Consolidate route is gone from Pro Tools: the guide has a Track Bounce command.
    expect(page.mainText).not.toMatch(/Export Clips as Files|Edit > Consolidate|no single command/);
  });

  it("puts Consolidate/Export Tracks first in the Reaper section and Render last, and marks inferences as advice", () => {
    const reaper = page.main.match(/<h2 id="reaper">[\s\S]*?<h2 id="logic">/)?.[0] ?? "";
    expect(reaper.indexOf("Consolidate/Export Tracks")).toBeLessThan(reaper.indexOf("File, Render"));
    expect(reaper).toContain("exactly one file for each track");
    expect(reaper).toMatch(/Our advice, not the guide(?:'|&#x27;)s: if a track has a silence longer than that, even before its first sound/);
    expect(reaper).not.toMatch(/does not say how these files are named/);
    expect(page.mainText).toMatch(/Our advice: WAV and 24-bit, if they are offered\./);
    expect(page.mainText).toMatch(/Our advice: to keep the DAW's processing out of the files, make the inserts on audio tracks inactive first\. Leave an Instrument track's instrument active\./);
  });

  it("ends each DAW section with a link back to step 3, Check the folder, and Reaper's comes before Render", () => {
    expect(EXPORT_STEMS_GUIDE.howTo.id).toBe("how");
    expect(EXPORT_STEMS_GUIDE.howTo.steps[2].name).toBe("Check the folder.");
    for (const id of ["reaper", "logic", "protools"]) {
      const section = EXPORT_STEMS_GUIDE.after.find((x) => x.id === id)!;
      const carry = "Then carry on from step 3 of [the steps](#how).";
      expect(section.bullets).toContain(carry);
      expect(section.bullets!.indexOf(carry)).toBe(id === "reaper" ? section.bullets!.length - 2 : section.bullets!.length - 1);
    }
    expect(page.main).toContain('href="#how"');
  });

  it("puts the Go straight to line above the not-tried line", () => {
    expect(page.mainText.indexOf("Go straight to")).toBeLessThan(page.mainText.indexOf("We haven't tried"));
  });

  it("says what has not been tried once, in our own voice, and what the makers' pages leave open where it matters", () => {
    expect(page.mainText.match(/haven't tried/g)).toHaveLength(1);
    expect(page.mainText).toContain("We haven't tried these exports with SoundcheckPlayer yet.");
    expect(page.mainText).not.toMatch(/Nobody/);
    expect(page.mainText).toMatch(/Apple's page does not say where these files start/);
    expect(page.mainText).toMatch(/Apple's page does not say whether a mono track gives a mono file/);
    expect(page.mainText).toMatch(/The page does not list the choices/);
  });

  it("makes no hardware claim of its own", () => {
    expect(page.mainText).not.toMatch(/\btested\b|been run on|real XR18|real MR18/);
  });

  it("is linked from the main guide's multitrack section and from Support's choose-a-folder answer, and is in llms-full", () => {
    const main = renderPage(<VirtualSoundcheckPage />);
    expect(main.main.match(/<section[^>]*aria-labelledby="source"[\s\S]*?<\/section>/)?.[0]).toContain(`href="${EXPORT_STEMS_GUIDE.path}"`);
    const support = renderPage(<SupportPage />);
    expect(support.main).toContain(`href="${EXPORT_STEMS_GUIDE.path}"`);
    expect(llmsFullTxt()).toContain(`https://soundcheckplayer.app${EXPORT_STEMS_GUIDE.path}`);
    expect(llmsTxt()).toContain("We haven't tried these exports with SoundcheckPlayer yet.");
  });
});
