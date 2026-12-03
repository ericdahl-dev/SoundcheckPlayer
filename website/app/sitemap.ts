import type { MetadataRoute } from "next";
import { SITE_URL } from "@/lib/site";

export const dynamic = "force-static";

export default function sitemap(): MetadataRoute.Sitemap {
  // Every page of the site. The pages other than the home page have no trailing slash: nginx serves privacy.html,
  // support.html and virtual-soundcheck.html at those addresses.
  return [
    { url: `${SITE_URL}/` },
    { url: `${SITE_URL}/privacy` },
    { url: `${SITE_URL}/support` },
    { url: `${SITE_URL}/virtual-soundcheck` },
  ];
}
