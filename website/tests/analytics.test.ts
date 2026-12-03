import { readFileSync } from "node:fs";
import path from "node:path";
import { INTERNAL_KEY, POSTHOG_ASSETS_HOST, POSTHOG_HOST, POSTHOG_OPTIONS, internalGuard, posthogInitScript } from "@/lib/analytics";

const ROOT = path.resolve(__dirname, "..");
const csp = readFileSync(path.join(ROOT, "nginx.conf"), "utf8").match(/Content-Security-Policy "([^"]+)"/)?.[1] ?? "";

describe("visit counts (PostHog Owned Sites, the same setup as showrecorder.app)", () => {
  it("uses the Owned Sites public project key", () => {
    // The same public key as showrecorder.app's lib/analytics.ts: Owned Sites, filtered by $host.
    expect(posthogInitScript()).toContain('posthog.init("phc_uzsUUTbN2k3EJVDvtTGBtrRgPmdWrRxzxbLZcsw7Vvm4", {');
  });

  it("counts pageviews without cookies, autocapture or recordings", () => {
    expect(POSTHOG_OPTIONS).toMatchObject({
      api_host: "https://us.i.posthog.com",
      persistence: "memory",
      cookieless_mode: "always",
      autocapture: false,
      disable_session_recording: true,
      disable_surveys: true,
      person_profiles: "identified_only",
    });
  });

  it("is allowed by the Content-Security-Policy, and so is the Buttondown form", () => {
    expect(csp).toMatch(new RegExp(`script-src [^;]*${POSTHOG_ASSETS_HOST.replace(/\./g, "\\.")}`));
    expect(csp).toMatch(new RegExp(`connect-src [^;]*${POSTHOG_HOST.replace(/\./g, "\\.")}`));
    expect(csp).toMatch(/form-action 'self' https:\/\/buttondown\.com/);
  });
});

describe("the owner's own visits", () => {
  function loads(search: string, stored: string | null) {
    const store = new Map<string, string>(stored === null ? [] : [[INTERNAL_KEY, stored]]);
    const window = {
      location: { search },
      localStorage: {
        getItem: (k: string) => store.get(k) ?? null,
        setItem: (k: string, v: string) => void store.set(k, v),
        removeItem: (k: string) => void store.delete(k),
      },
    };
    let loaded = false;
    new Function("window", "__load", internalGuard("__load()"))(window, () => (loaded = true));
    return { loaded, stored: store.get(INTERNAL_KEY) ?? null };
  }

  it("loads for ordinary visitors and stores nothing", () => {
    expect(loads("", null)).toEqual({ loaded: true, stored: null });
  });

  it("?internal=1 skips PostHog in this browser from then on, ?internal=0 clears it", () => {
    expect(loads("?internal=1", null)).toEqual({ loaded: false, stored: "1" });
    expect(loads("", "1")).toEqual({ loaded: false, stored: "1" });
    expect(loads("?internal=0", "1")).toEqual({ loaded: true, stored: null });
  });
});
