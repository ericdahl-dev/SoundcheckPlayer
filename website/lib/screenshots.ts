// Screenshots on the page, in public/images/, from the app repo's docs/screenshots/67 (#67). Each one shows the
// fixture Takes of "Saturday Show" (Kick, Snare, OH and so on). Never use a shot of the Cambridge-MT test Stems
// ("Scarlett": Drums, Percussion, Maracas, Cabasa, Elec Piano Pad): they can't ship. That rules out every image in
// docs/screenshots/67-band and the c-preview-folder, d2 and f-ipad shots in 67.
//
// A shot has a Dark image (the site's default) and a light (Sunlight) one where the app has it; the page shows the
// one that matches the visitor's appearance.

export type Shot = { dark: string; light?: string; width: number; height: number; alt: string };

export const SHOTS = {
  // 67/b-playing-into-mixer-iphone-{dark,sunlight}.png
  player: {
    dark: "/images/player-dark.jpg",
    light: "/images/player-light.jpg",
    width: 506,
    height: 1100,
    alt: "SoundcheckPlayer on iPhone playing Saturday Show, Take 2, into an XR18: 16 Stems on channels 1-18 switched to USB, with Markers for Walk-in and Song 1.",
  },
  // 67/g-take-list-mini-player-iphone-{dark,sunlight}.png
  takes: {
    dark: "/images/takes-dark.jpg",
    light: "/images/takes-light.jpg",
    width: 506,
    height: 1100,
    alt: "The Takes of a ShowRecorder Show, each with its Stems and Markers, and Take 2 playing in the mini player.",
  },
  // 67/c-preview-every-lane-moves-iphone-dark.png (Dark only)
  preview: {
    dark: "/images/preview-dark.jpg",
    width: 506,
    height: 1100,
    alt: "Preview on: every Stem mixed to stereo on the phone, with no mixer set up.",
  },
} satisfies Record<string, Shot>;
