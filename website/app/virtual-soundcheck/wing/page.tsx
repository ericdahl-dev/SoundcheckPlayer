import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuidePage } from "@/components/GuidePage";
import { WING_GUIDE } from "@/lib/guides/wing";
import { pageMetadata } from "@/lib/pageMetadata";

// /virtual-soundcheck/wing: a virtual soundcheck on a Behringer WING, with the hand-set list. The words are in
// lib/guides/wing.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: WING_GUIDE.searchTitle ?? WING_GUIDE.title,
  description: WING_GUIDE.description,
  path: WING_GUIDE.path,
});

export default function WingGuidePage() {
  return <GuidePage guide={WING_GUIDE} campaign="virtual-soundcheck-wing" />;
}
