import { llmsFullTxt } from "@/lib/llms";

// /llms-full.txt: every page's words on one plain-text page, for AI assistants and AI search, as showrecorder.app has.
// The text is built in lib/llms.ts from the pages' own data.
export const dynamic = "force-static";

export function GET() {
  return new Response(llmsFullTxt(), { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
