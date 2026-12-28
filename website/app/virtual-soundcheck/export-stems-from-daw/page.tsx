import type { Metadata } from "next";
import { metadata as siteMetadata } from "@/app/layout";
import { GuidePage } from "@/components/GuidePage";
import { EXPORT_STEMS_GUIDE } from "@/lib/guides/exportStems";
import { pageMetadata } from "@/lib/pageMetadata";

// /virtual-soundcheck/export-stems-from-daw: exporting Stems from a DAW for a virtual soundcheck. The words are in
// lib/guides/exportStems.ts.

export const metadata: Metadata = pageMetadata(siteMetadata, {
  name: EXPORT_STEMS_GUIDE.searchTitle ?? EXPORT_STEMS_GUIDE.title,
  description: EXPORT_STEMS_GUIDE.description,
  path: EXPORT_STEMS_GUIDE.path,
});

export default function ExportStemsGuidePage() {
  return <GuidePage guide={EXPORT_STEMS_GUIDE} campaign="virtual-soundcheck-export-stems" />;
}
