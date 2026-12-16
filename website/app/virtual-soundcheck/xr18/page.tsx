import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuidePage } from "@/components/GuidePage";
import { XR18_GUIDE } from "@/lib/guides/xr18";
import { pageMetadata } from "@/lib/pageMetadata";

// /virtual-soundcheck/xr18: a virtual soundcheck on an XR18 or MR18. The words are in lib/guides/xr18.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: XR18_GUIDE.searchTitle ?? XR18_GUIDE.title,
  description: XR18_GUIDE.description,
  path: XR18_GUIDE.path,
});

export default function Xr18GuidePage() {
  return <GuidePage guide={XR18_GUIDE} campaign="virtual-soundcheck-xr18" />;
}
