import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuidePage } from "@/components/GuidePage";
import { X32_GUIDE } from "@/lib/guides/x32";
import { pageMetadata } from "@/lib/pageMetadata";

// /virtual-soundcheck/x32: a virtual soundcheck on an X32 or M32. The words are in lib/guides/x32.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: X32_GUIDE.searchTitle ?? X32_GUIDE.title,
  description: X32_GUIDE.description,
  path: X32_GUIDE.path,
});

export default function X32GuidePage() {
  return <GuidePage guide={X32_GUIDE} campaign="virtual-soundcheck-x32" />;
}
