import type { Metadata } from "next";
import { SITE_NAME } from "@/lib/site";

// Title, description and canonical address for a page other than the home page. Next replaces the layout's
// openGraph and twitter objects whole when a page sets them, so each starts from the layout's (`base`) and changes
// only what is this page's own: the share image and site name stay.
export function pageMetadata(base: Metadata, page: { name: string; description: string; path: string }): Metadata {
  const title = `${page.name} - ${SITE_NAME}`;
  return {
    title,
    description: page.description,
    alternates: { canonical: page.path },
    openGraph: { ...base.openGraph, url: page.path, title, description: page.description },
    twitter: { ...base.twitter, title, description: page.description },
  };
}
