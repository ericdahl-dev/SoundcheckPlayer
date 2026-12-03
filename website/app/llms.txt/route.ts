import { llmsTxt } from "@/lib/llms";

// /llms.txt (llmstxt.org): the site's facts on one plain-text page, for AI assistants and AI search.
// The text is built in lib/llms.ts.
export const dynamic = "force-static";

export function GET() {
  return new Response(llmsTxt(), { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
