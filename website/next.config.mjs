import { fileURLToPath } from "node:url";

/** @type {import('next').NextConfig} */
const nextConfig = {
  // A static export: `yarn build` writes the whole site to out/, which nginx serves.
  output: "export",
  // No image server in a static export; screenshots are pre-sized in public/images.
  images: { unoptimized: true },
  // Writes 404.html rather than 404/index.html.
  trailingSlash: false,
  reactStrictMode: true,
  // website/ is its own project inside the app repo; stop Next guessing a root from parent lockfiles.
  turbopack: { root: fileURLToPath(new URL(".", import.meta.url)) },
};

export default nextConfig;
