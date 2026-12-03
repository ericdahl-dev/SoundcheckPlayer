// Screenshots on the page, in public/images/. The hero's iPad and iPhone come from the raw App Store frames in
// docs/app-store/screenshots (scripts/hero-images.sh makes them); the rest from the app repo's docs/screenshots/67 (#67). Each one shows the
// fixture Takes of "Saturday Show" (Kick, Snare, OH and so on). Never use a shot of the Cambridge-MT test Stems
// ("Scarlett": Drums, Percussion, Maracas, Cabasa, Elec Piano Pad): they can't ship. That rules out every image in
// docs/screenshots/67-band and the c-preview-folder, d2 and f-ipad shots in 67.
//
// A shot has a Dark image (the site's default) and a light (Sunlight) one where the app has it; the page shows the
// one that matches the visitor's appearance.

export type Shot = {
  dark: string;
  light?: string;
  width: number;
  height: number;
  alt: string;
  // The frame drawn around it: a phone (the default) or an iPad.
  device?: "phone" | "ipad";
};

export const SHOTS = {
  // The hero's pair, as on showrecorder.app: the iPad's meters lead, and the iPhone stands at its foot. Dark only.
  // app-store/screenshots/ipad-13/03-jump-to-song-dark.png, not frame 1: its meters are being retaken with calmer levels.
  heroIpad: {
    dark: "/images/ipad-jump-to-song-dark.jpg",
    width: 900,
    height: 1200,
    device: "ipad",
    alt: "SoundcheckPlayer on iPad playing Saturday Show, Take 2, into an XR18: 10 Stems from Kick to Click on channels 1-12 switched to USB, jumped to the Song 2 Marker at 1:11.",
  },
  // app-store/screenshots/iphone-6.9/02-take-list-mini-player-dark.png
  heroPhone: {
    dark: "/images/iphone-take-list-dark.jpg",
    width: 400,
    height: 869,
    alt: "SoundcheckPlayer on iPhone: the two Takes of Saturday Show, each with its Stems and Markers, and Take 2 playing in the mini player.",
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
