// Screenshots on the page, in public/images/. All are the app's own App Store frames of the fixture Show "Saturday
// Show" (Kick, Snare, OH and so on), from docs/app-store/screenshots (iphone-6.9 and ipad-13, made by
// scripts/capture_screenshots.sh), scaled down to JPEG: the iPhone frames to 600 px wide, the iPad's to 900. Taken in
// the Simulator from a Debug build, so the meters move to a silent stand-in interface, not a real XR18 (frame 10, the
// switch question, was answered by ShowRecorder's mixer simulator). Never use a shot of the Cambridge-MT test Stems
// ("Scarlett": Drums, Percussion, Maracas, Cabasa, Elec Piano Pad): they can't ship. That rules out every image in
// docs/screenshots/67-band and the c-preview-folder, d2 and f-ipad shots in 67.
//
// The page is Dark, like the app's default, so every shot is the app's Dark frame.

export type Shot = {
  dark: string;
  light?: string;
  width: number;
  height: number;
  alt: string;
  // The frame drawn around it: a phone (the default) or an iPad.
  device?: "phone" | "ipad";
};

// A 6.9" iPhone frame (1320 x 2868) at 600 px wide, and a 13" iPad frame (2064 x 2752) at 900.
const PHONE = { width: 600, height: 1304 } as const;
const IPAD = { width: 900, height: 1200, device: "ipad" } as const;

export const SHOTS = {
  // ipad-13/03-jump-to-song-dark.png
  heroIpad: {
    dark: "/images/ipad-jump-to-song-dark.jpg",
    ...IPAD,
    alt: "SoundcheckPlayer on iPad playing Saturday Show, Take 2, into an XR18: 10 Stems from Kick to Click on channels 1-12 switched to USB, jumped to the Song 2 Marker at 1:11.",
  },
  // iphone-6.9/02-take-list-mini-player-dark.png (400 px wide, from before)
  heroPhone: {
    dark: "/images/iphone-take-list-dark.jpg",
    width: 400,
    height: 869,
    alt: "SoundcheckPlayer on iPhone: the two Takes of Saturday Show, each with its Stems and Markers, and Take 2 playing in the mini player.",
  },
  // iphone-6.9/01-playing-into-mixer-dark.png
  player: {
    dark: "/images/iphone-playing-into-mixer-dark.jpg",
    ...PHONE,
    alt: "The player on iPhone: Take 2 playing at 0:11, a meter for each of 12 channels with its Stem's name, the chips 192.168.1.20, 1-12 on USB and 10 Stems, and the Markers Walk-in, Song 1 and Song 2.",
  },
  // ipad-13/01-playing-into-mixer-dark.png
  ipadPlayer: {
    dark: "/images/ipad-playing-into-mixer-dark.jpg",
    ...IPAD,
    alt: "The player on iPad: Saturday Show, Take 2, playing into an XR18 with channels 1-12 on USB, a meter for each Stem and a row of Markers.",
  },
  // iphone-6.9/03-jump-to-song-dark.png
  jumpToSong: {
    dark: "/images/iphone-jump-to-song-dark.jpg",
    ...PHONE,
    alt: "A ShowRecorder Take playing from the Song 2 Marker at 1:10, with the Markers Song 2, Song 3 and Outro in a row under the meters.",
  },
  // iphone-6.9/07-folder-of-stems-dark.png
  folderOfStems: {
    dark: "/images/iphone-folder-of-stems-dark.jpg",
    ...PHONE,
    alt: "A Folder of Stems from a DAW playing: Saturday Show Stems, 10 Stems, each name under its channel's meter, with 10-second skips.",
  },
  // iphone-6.9/10-switch-to-usb-dark.png
  switchToUsb: {
    dark: "/images/iphone-switch-to-usb-dark.jpg",
    ...PHONE,
    alt: "Play pressed with a Mixer set up: the app asks Switch Channels 1-12 to USB?, with Switch and play and Play without switching.",
  },
  // iphone-6.9/08-restore-banner-dark.png
  restore: {
    dark: "/images/iphone-restore-banner-dark.jpg",
    ...PHONE,
    alt: "Paused, with the banner Channels 1-12 are still playing from USB and its Restore button.",
  },
  // iphone-6.9/09-hand-set-list-dark.png
  handSet: {
    dark: "/images/iphone-hand-set-list-dark.jpg",
    ...PHONE,
    alt: "The Mixer sheet with no Mixer set up: set these to USB on the mixer, 1 Kick, 2 Snare, 3 Hat, 4-5 OH and on to 12 Click.",
  },
  // iphone-6.9/04-preview-on-speaker-dark.png
  preview: {
    dark: "/images/iphone-preview-on-speaker-dark.jpg",
    ...PHONE,
    alt: "Preview on: all 10 Stems mixed to stereo on the phone's speaker, for prep, with No mixer in the chips.",
  },
} satisfies Record<string, Shot>;

// Shots of iOS itself, not of the app, for the guide on /virtual-soundcheck. They stay out of SHOTS, which the home
// page's structured data lists as the app's own screenshots.
export const GUIDE_SHOTS = {
  // The step "Choose the folder." on /virtual-soundcheck: the iPhone folder picker inside a folder of Stems (a DAW
  // export, docs/app-store/fixture/Saturday Show Stems, in On My iPhone), with its files grayed out and Open at the
  // top, as a tester saw it (#143). The picker cuts the folder's name short ("Saturday Sho..."), so the alt text
  // doesn't name it. Taken in the iPhone 17 Pro Max Simulator (iOS 27.2, Dark) and cropped to the picker. Dark only.
  folderPicker: {
    dark: "/images/folder-picker-stems-dark.jpg",
    width: 600,
    height: 1220,
    alt: "The iPhone folder picker open in a folder of Stems: its files, 01 Kick to 10 Click, look gray, and Open is at the top right.",
  },
} satisfies Record<string, Shot>;
