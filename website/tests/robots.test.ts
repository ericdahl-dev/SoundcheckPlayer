import robots from "@/app/robots";
import { AI_CRAWLERS } from "@/lib/site";

// robots.txt names the crawlers behind AI search and assistants, so the policy is stated: all of them may read the
// site. The first rule (every crawler) and the sitemap line are for search engines and stay as they were.

const rules = [robots().rules].flat();

describe("robots.txt", () => {
  it("still allows every crawler first and names the sitemap", () => {
    expect(rules[0]).toEqual({ userAgent: "*", allow: "/" });
    expect(robots().sitemap).toBe("https://soundcheckplayer.app/sitemap.xml");
  });

  it("names the AI crawlers, each allowed everywhere", () => {
    for (const bot of ["GPTBot", "OAI-SearchBot", "ChatGPT-User", "ClaudeBot", "PerplexityBot", "Google-Extended"]) {
      expect(AI_CRAWLERS).toContain(bot);
    }
    expect(rules.slice(1)).toEqual(AI_CRAWLERS.map((userAgent) => ({ userAgent, allow: "/" })));
  });

  it("blocks nothing", () => {
    for (const r of rules) expect(r.disallow).toBeUndefined();
  });
});
