import { readFileSync, readdirSync, statSync } from "node:fs";
import path from "node:path";
import { CHATWOOT_BASE_URL, CHATWOOT_SETTINGS, CHATWOOT_WEBSITE_TOKEN, bubbleVisible } from "@/lib/chat";
import { CONTACT_EMAIL } from "@/lib/site";

// Support chat, ported from showrecorder.app (its website/lib/chat.ts and tests/chat.test.ts): Chatwoot, self-hosted
// at chatwoot.ericdahl.dev, loaded only when the visitor presses the bubble.

const ROOT = path.resolve(__dirname, "..");
const read = (...p: string[]) => readFileSync(path.join(ROOT, ...p), "utf8");
const csp = () => read("nginx.conf").match(/Content-Security-Policy "([^"]+)"/)?.[1] ?? "";
const directive = (name: string) =>
  csp()
    .split(";")
    .map((d) => d.trim())
    .find((d) => d.startsWith(`${name} `)) ?? "";

function files(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const full = path.join(dir, name);
    return statSync(full).isDirectory() ? files(full) : [full];
  });
}

// A minimal browser for lib/chat.ts: records injected scripts, dispatches window events, runs timers by hand.
function fakeBrowser() {
  const handlers: Record<string, (() => void)[]> = {};
  const timers: (() => void)[] = [];
  const scripts: { src: string; async: boolean; onload?: () => void; onerror?: () => void; remove: () => void }[] = [];
  const toggles: (string | undefined)[] = [];
  let runs = 0;
  const win = {
    addEventListener: (name: string, h: () => void) => void (handlers[name] ??= []).push(h),
    removeEventListener: () => {},
    setTimeout: (fn: () => void) => timers.push(fn),
    clearTimeout: () => {},
    chatwootSettings: undefined as unknown,
    chatwootSDK: undefined as unknown,
    $chatwoot: undefined as unknown,
  };
  const doc = {
    createElement: () => {
      const s = { src: "", async: false, remove: () => scripts.splice(scripts.indexOf(s), 1) } as (typeof scripts)[number];
      return s;
    },
    body: { appendChild: (s: (typeof scripts)[number]) => void scripts.push(s) },
  };
  vi.stubGlobal("window", win);
  vi.stubGlobal("document", doc);
  return {
    win,
    scripts,
    toggles,
    runs: () => runs,
    emit: (name: string) => (handlers[name] ?? []).forEach((h) => h()),
    timeout: () => timers.splice(0).forEach((t) => t()),
    // The SDK arriving: it defines chatwootSDK, whose run() creates $chatwoot.
    loadScript: () => {
      win.chatwootSDK = {
        run: () => {
          runs++;
          win.$chatwoot = { toggle: (s?: string) => void toggles.push(s) };
        },
      };
      scripts[0].onload?.();
    },
  };
}

describe("support chat (Chatwoot, click to load)", () => {
  afterEach(() => {
    vi.unstubAllGlobals();
    vi.resetModules();
  });

  it("keeps the chat server and SoundcheckPlayer's own inbox token as inert constants", () => {
    expect(CHATWOOT_BASE_URL).toBe("https://chatwoot.ericdahl.dev");
    // The "SoundcheckPlayer Website" inbox; showrecorder.app has its own. Website tokens are public by design.
    expect(CHATWOOT_WEBSITE_TOKEN).toBe("GDx6KmSEEKkVTFPT2eXdqiy6");
    // The bubble depends on Chatwoot showing its own launcher once loaded; ours hides then.
    expect(CHATWOOT_SETTINGS.hideMessageBubble).toBe(false);
    const source = read("lib", "chat.ts");
    expect(source).toContain("/packs/js/sdk.js");
    expect(source).toMatch(/chatwoot:ready/);
    expect(source).toMatch(/toggle\("open"\)/);
    // The script is created only inside openChat, which only the click handlers call.
    expect(source.indexOf('createElement("script")')).toBeGreaterThan(source.indexOf("export function openChat"));
  });

  it("injects the SDK only on the first click, then opens the chat when it is ready", async () => {
    const b = fakeBrowser();
    const chat = await import("@/lib/chat");
    expect(b.scripts).toHaveLength(0);
    chat.openChat("bubble");
    expect(b.scripts).toHaveLength(1);
    expect(b.scripts[0].src).toBe("https://chatwoot.ericdahl.dev/packs/js/sdk.js");
    expect(chat.chatState()).toEqual({ status: "loading", source: "bubble" });
    // A second click on either control while it loads injects nothing more.
    chat.openChat("support");
    chat.openChat("bubble");
    expect(b.scripts).toHaveLength(1);
    b.loadScript();
    expect(b.runs()).toBe(1);
    expect(b.win.chatwootSettings).toEqual({ hideMessageBubble: false, position: "right", type: "standard" });
    b.emit("chatwoot:ready");
    expect(chat.chatState().status).toBe("loaded");
    expect(b.toggles).toEqual(["open"]);
  });

  it("just opens the chat when the other control already loaded it", async () => {
    const b = fakeBrowser();
    const chat = await import("@/lib/chat");
    chat.openChat("support");
    b.loadScript();
    b.emit("chatwoot:ready");
    chat.openChat("bubble");
    expect(b.scripts).toHaveLength(1);
    expect(b.runs()).toBe(1);
    expect(b.toggles).toEqual(["open", "open"]);
  });

  it("fails over to email for the control that was pressed, and can try again", async () => {
    const b = fakeBrowser();
    const chat = await import("@/lib/chat");
    chat.openChat("bubble");
    b.scripts[0].onerror?.();
    expect(chat.chatState()).toEqual({ status: "failed", source: "bubble" });
    expect(b.scripts).toHaveLength(0);
    chat.openChat("support");
    expect(chat.chatState()).toEqual({ status: "loading", source: "support" });
    expect(b.scripts).toHaveLength(1);
  });

  it("waits for a slow script again rather than injecting a second one", async () => {
    const b = fakeBrowser();
    const chat = await import("@/lib/chat");
    chat.openChat("bubble");
    b.timeout();
    expect(chat.chatState().status).toBe("failed");
    chat.openChat("bubble");
    expect(b.scripts).toHaveLength(1);
    b.loadScript();
    b.emit("chatwoot:ready");
    expect(chat.chatState().status).toBe("loaded");
  });

  it("puts the bubble in the root layout, so it is on every page", () => {
    const layout = read("app", "layout.tsx");
    expect(layout).toMatch(/import \{ ChatBubble \} from "@\/components\/ChatBubble"/);
    expect(layout.match(/<ChatBubble \/>/g)).toHaveLength(1);
    const bubble = read("components", "ChatBubble.tsx");
    expect(bubble).toMatch(/"use client"/);
    expect(bubble).toMatch(/useChat\("bubble"\)/);
    expect(bubble).toMatch(/<button[\s\S]*?aria-label="Chat with SoundcheckPlayer support"/);
    expect(bubble).toMatch(/aria-live="polite"/);
    expect(bubble).toMatch(/CONTACT_EMAIL/);
    // Hidden once loaded: Chatwoot's own launcher is then in the same spot.
    expect(bubble).toMatch(/status === "loaded"\) return null/);
    expect(bubble).not.toMatch(/<img|src=/);
    // This site counts only Get the beta and sign-ups (the privacy section says so), so the chat sends no event.
    expect(bubble).not.toMatch(/data-track|trackAttrs/);
  });

  it("styles the bubble as a fixed launcher in Chatwoot's spot, in the site's button colors, with motion only when allowed", () => {
    const css = read("app", "globals.css");
    const rule = css.match(/\.chat-bubble \{[^}]+\}/)?.[0] ?? "";
    expect(rule).toMatch(/position: fixed/);
    expect(rule).toMatch(/right: 20px/);
    expect(rule).toMatch(/bottom: 20px/);
    const button = css.match(/\.chat-bubble-button \{[^}]+\}/)?.[0] ?? "";
    expect(button).toMatch(/width: 64px[^}]*height: 64px/);
    // SoundcheckPlayer's green (the same token as Get the beta), where showrecorder.app uses its red.
    expect(button).toMatch(/background: var\(--button-bg\)/);
    expect(button).toMatch(/color: var\(--button-ink\)/);
    // Narrow screens: 48 px (over the 44 px tap target) and 16 px offsets.
    const narrow = css.split("@media (max-width: 480px)").slice(1).join("");
    expect(narrow).toMatch(/\.chat-bubble \{\s*right: 16px;\s*bottom: 16px;/);
    expect(narrow).toMatch(/\.chat-bubble-button \{\s*width: 48px;\s*height: 48px;/);
    expect(css).toMatch(/\.chat-bubble-button:focus-visible \{[^}]*outline: 3px solid var\(--focus\)/);
    const motion = css.split("@media (prefers-reduced-motion: no-preference)").slice(1).join("");
    expect(motion).toMatch(/\.chat-bubble-spinner \{\s*animation/);
    expect(css.replace(/@media \(prefers-reduced-motion: no-preference\) \{[\s\S]*?\n\}/g, "")).not.toMatch(/animation: chat-bubble/);
    // While loading it is also dimmed, a cue that needs no motion.
    expect(css).toMatch(/\.chat-bubble-button\[aria-busy="true"\]\s*\{[^}]*cursor:\s*progress[^}]*opacity:\s*0\.8/);
  });

  it("leaves room under the footer, so the last line can scroll clear of the bubble (64 px plus 20 px, a phone's 48 plus 16)", () => {
    const css = read("app", "globals.css");
    const footer = css.match(/\.site-footer\s*\{[^}]*\}/)?.[0] ?? "";
    expect(footer).toMatch(/padding-block:\s*\d+px\s+(9\d|1\d\d)px/);
    expect(css).toMatch(/@media \(max-width: 480px\) \{\s*(?:footer\.closing)?\.site-footer \{\s*padding-bottom:\s*(6\d|[7-9]\d|1\d\d)px/);
  });

  it("never warms up a connection to the chat server before the click", () => {
    const sources = ["app", "components", "lib"].flatMap((dir) => files(path.join(ROOT, dir)));
    expect(sources.some((f) => f.endsWith(path.join("lib", "chat.ts")))).toBe(true);
    for (const file of sources) {
      if (!/\.(tsx?|mdx)$/.test(file)) continue;
      const text = readFileSync(file, "utf8");
      if (!/chatwoot|lib\/chat"/i.test(text)) continue;
      // No <link rel="preconnect|dns-prefetch|prefetch|preload"> and no react-dom resource hints.
      expect(text, file).not.toMatch(/rel=["{]*["'](?:preconnect|dns-prefetch|prefetch|preload)/);
      expect(text, file).not.toMatch(/\b(?:preconnect|prefetchDNS|preload|preinit)\(/);
    }
  });

  it("is allowed by the CSP, for exactly the chat host, as on showrecorder.app", () => {
    expect(directive("script-src")).toBe("script-src 'self' 'unsafe-inline' https://us-assets.i.posthog.com https://chatwoot.ericdahl.dev");
    expect(directive("frame-src")).toBe("frame-src https://chatwoot.ericdahl.dev");
    expect(directive("connect-src")).toBe(
      "connect-src 'self' https://us.i.posthog.com https://us-assets.i.posthog.com https://chatwoot.ericdahl.dev wss://chatwoot.ericdahl.dev",
    );
    expect(directive("img-src")).toBe("img-src 'self' data: https://chatwoot.ericdahl.dev");
    expect(directive("default-src")).toBe("default-src 'self'");
    expect(directive("frame-ancestors")).toBe("frame-ancestors 'none'");
  });
});

describe("bubbleVisible", () => {
  it("is false on /support, which has its own Chat with us button, with or without a trailing slash", () => {
    expect(bubbleVisible("/support")).toBe(false);
    expect(bubbleVisible("/support/")).toBe(false);
  });

  it("is true on every other page, including look-alike paths", () => {
    for (const p of ["/", "/privacy", "/supporters", "/docs/support"]) {
      expect(bubbleVisible(p)).toBe(true);
    }
  });

  it("is true when the path is not known yet", () => {
    expect(bubbleVisible(null)).toBe(true);
  });

  it("is what ChatBubble asks for the current path", () => {
    const src = read("components", "ChatBubble.tsx");
    expect(src).toMatch(/usePathname/);
    expect(src).toMatch(/bubbleVisible\(pathname\)/);
  });
});

describe("Chat with us on /support", () => {
  it("uses the shared loader, with the email fallback", () => {
    const source = read("components", "ChatButton.tsx");
    expect(source).toMatch(/"use client"/);
    expect(source).toMatch(/useChat\("support"\)/);
    expect(source).toMatch(/onClick=\{chat\.open\}/);
    expect(source).toMatch(/CONTACT_EMAIL/);
    expect(source).not.toContain("sdk.js");
    expect(source).not.toMatch(/data-track|trackAttrs/);
  });

  it("is dimmed while it loads, the same as the bubble", () => {
    const css = read("app", "globals.css");
    const button = css.match(/\.chat-button\[aria-busy="true"\]\s*\{[^}]*opacity:\s*([\d.]+)/)?.[1];
    const bubble = css.match(/\.chat-bubble-button\[aria-busy="true"\]\s*\{[^}]*opacity:\s*([\d.]+)/)?.[1];
    expect(button).toBe(bubble);
    expect(css).toMatch(/\.chat-button \{[^}]*min-height: 44px[^}]*background: var\(--button-bg\)/);
    expect(css).toMatch(/\.chat-button:focus-visible \{[^}]*outline: 3px solid var\(--focus\)/);
  });
});

describe("the support email", () => {
  it("is SoundcheckPlayer's own mailbox", () => {
    expect(CONTACT_EMAIL).toBe("soundcheckplayer@ericdahl.dev");
  });
});
