import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuidePage } from "@/components/GuidePage";
import { IPHONE_GUIDE } from "@/lib/guides/iphone";
import { pageMetadata } from "@/lib/pageMetadata";

// /virtual-soundcheck/iphone: a virtual soundcheck from an iPhone, without a laptop. The words are in
// lib/guides/iphone.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: IPHONE_GUIDE.searchTitle ?? IPHONE_GUIDE.title,
  description: IPHONE_GUIDE.description,
  path: IPHONE_GUIDE.path,
});

export default function IphoneGuidePage() {
  return <GuidePage guide={IPHONE_GUIDE} campaign="virtual-soundcheck-iphone" />;
}
