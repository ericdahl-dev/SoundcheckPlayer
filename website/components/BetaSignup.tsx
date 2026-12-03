"use client";

import { BUTTONDOWN_ACTION, SIGNUP_INTEREST } from "@/lib/signup";

type PostHog = { capture: (event: string, props?: Record<string, string>) => void };

// The email sign-up for the beta. A plain form post that needs no JavaScript; with PostHog loaded, a submit is
// counted as signup_submit.
export function BetaSignup() {
  return (
    <form
      className="signup"
      action={BUTTONDOWN_ACTION}
      method="post"
      onSubmit={() => (window as unknown as { posthog?: PostHog }).posthog?.capture("signup_submit", { interest: SIGNUP_INTEREST })}
    >
      <label htmlFor="beta-email">Your email</label>
      <div className="signup-row">
        <input
          id="beta-email"
          type="email"
          name="email"
          required
          autoComplete="email"
          inputMode="email"
          placeholder="you@example.com"
        />
        <input type="hidden" name="metadata__interest" value={SIGNUP_INTEREST} />
        <input type="hidden" name="embed" value="1" />
        <button type="submit">Get the beta</button>
      </div>
      <p className="signup-note">
        Emails come from Eric Dahl, the developer, about SoundcheckPlayer only. You&apos;ll confirm your address
        first, and every email has a one-click unsubscribe. See <a href="#privacy">privacy</a>.
      </p>
    </form>
  );
}
