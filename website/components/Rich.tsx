import { Fragment } from "react";
import { parts } from "@/lib/guide";

// A guide's text with its [words](href) links drawn as links (lib/guide.ts). Text with no links renders as is.
export function Rich({ text }: { text: string }) {
  return (
    <>
      {parts(text).map((part, i) =>
        part.href ? (
          <a key={i} href={part.href}>
            {part.text}
          </a>
        ) : (
          <Fragment key={i}>{part.text}</Fragment>
        ),
      )}
    </>
  );
}
