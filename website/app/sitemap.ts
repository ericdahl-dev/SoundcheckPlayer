import type { MetadataRoute } from "next";
import { PAGE_DATES } from "@/lib/pageDates";
import { SITE_URL } from "@/lib/site";

export const dynamic = "force-static";

export default function sitemap(): MetadataRoute.Sitemap {
  // Every page of the site, with its last-edit date (lib/pageDates.ts). The pages other than the home page have no
  // trailing slash: nginx serves privacy.html, support.html, virtual-soundcheck.html and the guides by Mixer in virtual-soundcheck/ at those
  // addresses.
  return ["/", "/privacy", "/support", "/virtual-soundcheck", "/virtual-soundcheck/xr18", "/virtual-soundcheck/x32", "/virtual-soundcheck/wing", "/virtual-soundcheck/iphone", "/virtual-soundcheck/export-stems-from-daw"].map((route) => ({
    url: `${SITE_URL}${route}`,
    lastModified: PAGE_DATES[route].lastModified,
  }));
}
