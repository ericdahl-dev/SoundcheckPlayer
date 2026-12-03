import { betaCta, showRecorderLink } from "@/lib/site";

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
