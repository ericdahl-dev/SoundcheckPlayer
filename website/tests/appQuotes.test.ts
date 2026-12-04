import { execFileSync } from "node:child_process";
import path from "node:path";
import { STEPS } from "@/lib/virtualSoundcheck";

const VIRTUAL_SOUNDCHECK_STEPS_TEXT = STEPS.map((s) => s.text).join("\n");

// The virtual soundcheck page quotes the app's own words (the switch question, the Restore banner, the Mixer
// settings). A wording change in the app must reach the page: each phrase here is on the page and in the app.
const REPO = path.resolve(__dirname, "..", "..");
const inApp = (phrase: string) => {
  try {
    execFileSync("git", ["grep", "-q", "-F", phrase, "--", "App", "Packages/SoundcheckKit/Sources"], { cwd: REPO });
    return true;
  } catch {
    return false;
  }
};

const QUOTED = [
  "Mixer (XR18, MR18; X32 and M32 in testing)",
  "X-Air mixer (XR18, MR18)",
  "On the XR18's own Wi-Fi? Use",
  "Those channels will play the Stems instead of their inputs",
  "until you press Restore. Restore shows whenever playback is paused or stopped.",
  "still on USB",
];

describe("the virtual soundcheck page quotes the app as it is", () => {
  it.each(QUOTED)("%s is in the app and on the page", (phrase) => {
    expect(inApp(phrase), `app: ${phrase}`).toBe(true);
    expect(VIRTUAL_SOUNDCHECK_STEPS_TEXT, `page: ${phrase}`).toContain(phrase);
  });
});
