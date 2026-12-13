import type { Metadata } from "next";
import { SITE_NAME } from "@/lib/site";

// Title, description and canonical address for a page other than the home page. Next replaces the layout's
// openGraph and twitter objects whole when a page sets them, so each starts from the layout's (`base`) and changes
// only what is this page's own: the share image and site name stay.
//
// Search results cut a title at about 60 characters. When the name and " - SoundcheckPlayer" together would run past
// that, the title is the name alone; the site name still shows in results from the WebSite data and og:site_name.
export const TITLE_LIMIT = 60;

export function pageTitle(name: string): string {
  const withSite = `${name} - ${SITE_NAME}`;
  return withSite.length <= TITLE_LIMIT ? withSite : name;
}

export function pageMetadata(base: Metadata, page: { name: string; description: string; path: string }): Metadata {
  const title = pageTitle(page.name);
  return {
    title,
    description: page.description,
    alternates: { canonical: page.path },
    openGraph: { ...base.openGraph, url: page.path, title, description: page.description },
    twitter: { ...base.twitter, title, description: page.description },
  };
}
