// The image a pasted link shows in Facebook, iMessage, Slack and the like: public/og-image-vsc.png, 1200 x 630,
// made by scripts/og-image.sh. It is the app icon, the name and "Virtual soundcheck from your iPhone" on the site's
// Dark background. No screenshot, so no Stem names in it. Facebook caches it by URL: a new image gets a new file name.
export const OG_IMAGE = {
  url: "/og-image-vsc.png",
  width: 1200,
  height: 630,
  alt: "SoundcheckPlayer: virtual soundcheck from your iPhone.",
} as const;
