import { llmsFullTxt } from "@/lib/llms";

// /llms-full.txt: the facts, the home page's and /support's questions, and every guide in full, on one plain-text page for AI
// assistants and AI search, as showrecorder.app has. It leaves out /privacy and the home page's other sections.
// The text is built in lib/llms.ts from the pages' own data.
export const dynamic = "force-static";

export function GET() {
  return new Response(llmsFullTxt(), { headers: { "Content-Type": "text/plain; charset=utf-8" } });
}
