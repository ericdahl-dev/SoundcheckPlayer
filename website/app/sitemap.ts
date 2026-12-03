import type { MetadataRoute } from "next";
import { SITE_URL } from "@/lib/site";

export const dynamic = "force-static";

export default function sitemap(): MetadataRoute.Sitemap {
  // Every page of the site. /privacy and /support have no trailing slash: nginx serves privacy.html and support.html
  // at those addresses.
  return [{ url: `${SITE_URL}/` }, { url: `${SITE_URL}/privacy` }, { url: `${SITE_URL}/support` }];
}
