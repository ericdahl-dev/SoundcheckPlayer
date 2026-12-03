import sitemap from "@/app/sitemap";
import { SUPPORT_CONTACT_URL, betaCta, showRecorderLink } from "@/lib/site";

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
  it("is one address: ShowRecorder's support page, tagged, until SoundcheckPlayer has its own", () => {
    expect(SUPPORT_CONTACT_URL).toBe(showRecorderLink("/support", "support"));
    expect(SUPPORT_CONTACT_URL).toMatch(/^https:\/\/showrecorder\.app\/support\?utm_source=soundcheckplayer&utm_campaign=support$/);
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
