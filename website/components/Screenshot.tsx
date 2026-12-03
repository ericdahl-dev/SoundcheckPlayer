import type { Shot } from "@/lib/screenshots";

// A phone or iPad screenshot that matches the visitor's appearance: the light image when the system is light, the Dark one
// otherwise. <picture> downloads only the one it shows. Plain <img>: a static export has no image server.
export function Screenshot({ shot, priority = false }: { shot: Shot; priority?: boolean }) {
  return (
    <picture className={`device device--${shot.device ?? "phone"}`}>
      {shot.light && <source media="(prefers-color-scheme: light)" srcSet={shot.light} />}
      <img
        src={shot.dark}
        width={shot.width}
        height={shot.height}
        alt={shot.alt}
        loading={priority ? "eager" : "lazy"}
        fetchPriority={priority ? "high" : undefined}
        decoding="async"
      />
    </picture>
  );
}
