import { readFileSync } from "node:fs";
import path from "node:path";
import sitemap from "@/app/sitemap";
import { CONTACT_EMAIL, SUPPORT_CONTACT_URL, betaCta, showRecorderLink } from "@/lib/site";

describe("links to showrecorder.app", () => {
  it("carry the soundcheckplayer source and the landing campaign", () => {
    expect(showRecorderLink()).toBe("https://showrecorder.app/?utm_source=soundcheckplayer&utm_campaign=landing");
    expect(showRecorderLink("/support")).toBe(
      "https://showrecorder.app/support?utm_source=soundcheckplayer&utm_campaign=landing",
    );
  });
});

describe("the Get the beta button", () => {
  it("goes to the email sign-up while there is no public TestFlight link", () => {
    expect(betaCta(null)).toEqual({ href: "#beta", testflight: false });
  });

  it("goes to TestFlight once the link is set", () => {
    expect(betaCta("https://testflight.apple.com/join/abc123")).toEqual({
      href: "https://testflight.apple.com/join/abc123",
      testflight: true,
    });
  });
});

describe("the support contact", () => {
  it("is one address: SoundcheckPlayer's own mailbox", () => {
    expect(CONTACT_EMAIL).toBe("soundcheckplayer@ericdahl.dev");
    expect(SUPPORT_CONTACT_URL).toBe("mailto:soundcheckplayer@ericdahl.dev");
  });

  it("is no longer waiting on the owner's choice", () => {
    const source = readFileSync(path.resolve(__dirname, "..", "lib", "site.ts"), "utf8");
    expect(source).not.toMatch(/TODO/);
  });
});

describe("the sitemap", () => {
  it("lists the home page, /privacy, /support and /virtual-soundcheck, with no trailing slash on the pages", () => {
    const urls = sitemap().map((entry) => entry.url);
    expect(urls).toContain("https://soundcheckplayer.app/");
    expect(urls).toContain("https://soundcheckplayer.app/privacy");
    expect(urls).toContain("https://soundcheckplayer.app/support");
    expect(urls).toContain("https://soundcheckplayer.app/virtual-soundcheck");
  });
});
