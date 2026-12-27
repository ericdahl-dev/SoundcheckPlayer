import { execFileSync } from "node:child_process";
import { readFileSync } from "node:fs";
import path from "node:path";
import ExportStemsPage, { metadata } from "@/app/virtual-soundcheck/export-stems-from-daw/page";
import VirtualSoundcheckPage from "@/app/virtual-soundcheck/page";
import SupportPage from "@/app/support/page";
import { EXPORT_STEMS_GUIDE } from "@/lib/guides/exportStems";
import { GUIDE_PAGES } from "@/lib/guideLinks";
import { llmsFullTxt } from "@/lib/llms";
import { renderPage } from "./render";
import { describeGuide } from "./guideChecks";

// /virtual-soundcheck/export-stems-from-daw: exporting Stems from a DAW for a virtual soundcheck. The app's side is
// read from the Swift code; the DAW steps are from each maker's documentation (listed under Sources). Nobody has
// recorded running these exports through the app, so the page says so and claims no test.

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

  it("quotes the app's own words, which are in the app", () => {
    for (const phrase of ["Edit channels", "Don't play", "Choose folder", "Where are your Stems?", "Reset to automatic"]) {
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

  it("uses the menu and option names the makers' pages use", () => {
    expect(page.mainText).toContain("Stems (selected tracks)");
    expect(page.mainText).toContain("Custom time range");
    expect(page.mainText).toContain("File > Export > All Tracks as Audio Files");
    expect(page.mainText).toContain("Bypass Effect Plug-ins");
    expect(page.mainText).toContain("Include Volume/Pan Automation");
    expect(page.mainText).toContain("Edit > Consolidate");
    expect(page.mainText).toContain("Export Clips as Files");
  });

  it("says plainly what has not been tried, and what the makers' pages leave open", () => {
    expect(page.mainText).toContain("Nobody has recorded running these exports through SoundcheckPlayer.");
    expect(page.mainText).toMatch(/Apple's page does not say where these files start/);
    expect(page.mainText).toMatch(/does not say how an exported file is named/);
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
  });
});
