import { SITE_NAME, betaCta } from "@/lib/site";
import { GUIDE_PAGES } from "@/lib/guideLinks";

const Chev = () => (
  <svg className="chev" viewBox="0 0 12 12" aria-hidden="true">
    <path d="M3 4.5l3 3 3-3" fill="none" stroke="currentColor" strokeWidth="1.5" strokeLinecap="round" strokeLinejoin="round" />
  </svg>
);

// The kit's drawn arrow, the last child of a primary button (data-buttons="arrow").
export const Arrow = () => (
  <svg className="m-arrow" viewBox="0 0 12 12" aria-hidden="true">
    <path className="m-arrow__stem" d="M1 6h8" />
    <path className="m-arrow__head" d="M4.5 2.5 8 6l-3.5 3.5" />
  </svg>
);

export type Current = "home" | "guide" | "support" | "privacy";

// The header on every page: the kit's fixed nav bar (nav-mega, dealt). The name, four words, and Get the beta. "App"
// opens a panel of the home page's sections and the guide; a click on it goes to the first of them. "Guides" opens a
// panel of every guide page (GUIDE_PAGES), by Mixer and the others; a click on it goes to the main guide. On the home page
// the links are #ids; on another page they lead back to the home page's sections. Get the beta goes to TestFlight
// (or the sign-up, while there is no public link) and is counted as join_beta_clicked.
export function SiteHeader({ current = "home" }: { current?: Current }) {
  const cta = betaCta();
  const home = current === "home";
  const at = (id: string) => (home ? `#${id}` : `/#${id}`);
  const ctaHref = cta.testflight || home ? cta.href : `/${cta.href}`;
  return (
    <header className="nav">
      <div className="wrap nav__bar">
        <a className="skip-link" href="#main">
          Skip to content
        </a>
        <a className="nav__logo" href="/">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/images/app-icon-256.png" width={24} height={24} alt="" className="nav__icon" />
          {SITE_NAME}
        </a>
        <nav className="nav__links" aria-label="Main">
          <div className="nav__item">
            <a className="nav__link" href={at("player")}>
              App <Chev />
            </a>
            <div className="nav__menu">
              <div className="wrap grid">
                <div className="menu-col span-3">
                  <p className="t-label">Play</p>
                  <a href={at("player")}>
                    The player<span>Every Stem on its own channel</span>
                  </a>
                  <a href={at("folders")}>
                    Folders<span>ShowRecorder or a DAW export</span>
                  </a>
                  <a href={at("prep")}>
                    Preview<span>Learn the show on the way</span>
                  </a>
                </div>
                <div className="menu-col span-3">
                  <p className="t-label">The Mixer</p>
                  <a href={at("mixers")}>
                    Switch to USB<span>The inputs switched for you</span>
                  </a>
                  <a href={at("mixers")}>
                    Other Mixers<span>A list to set by hand</span>
                  </a>
                  <a href="/virtual-soundcheck">
                    The guide<span>Step by step, for USB Mixers</span>
                  </a>
                </div>
                <a className="menu-card span-3 start-10" href="/virtual-soundcheck">
                  <div className="panel">
                    {/* eslint-disable-next-line @next/next/no-img-element */}
                    <img
                      className="frame__img menu-card__shot"
                      src="/images/iphone-switch-to-usb-dark.jpg"
                      alt="SoundcheckPlayer asking: Switch Channels 1-12 to USB?"
                      loading="lazy"
                    />
                  </div>
                  <span className="t-card">How to do a virtual soundcheck</span>
                  <span className="t-small muted">From the first file to Restore</span>
                </a>
              </div>
            </div>
          </div>
          <div className="nav__item">
            <a className="nav__link" href={at("mixers")}>
              Mixers
            </a>
          </div>
          <div className="nav__item">
            <a className="nav__link" href="/virtual-soundcheck" aria-current={current === "guide" ? "page" : undefined}>
              Guides <Chev />
            </a>
            <div className="nav__menu">
              <div className="wrap grid">
                <div className="menu-col span-3">
                  <p className="t-label">By Mixer</p>
                  {GUIDE_PAGES.filter((g) => g.group === "mixer").map((g) => (
                    <a key={g.href} href={g.href}>
                      {g.text}
                      <span>{g.menu}</span>
                    </a>
                  ))}
                </div>
                <div className="menu-col span-3">
                  <p className="t-label">Guides</p>
                  {GUIDE_PAGES.filter((g) => g.group === "guide").map((g) => (
                    <a key={g.href} href={g.href}>
                      {g.text}
                      <span>{g.menu}</span>
                    </a>
                  ))}
                </div>
              </div>
            </div>
          </div>
          <div className="nav__item">
            <a className="nav__link" href="/support" aria-current={current === "support" ? "page" : undefined}>
              Support
            </a>
          </div>
        </nav>
        <div className="nav__actions">
          <a
            href={ctaHref}
            className="btn btn--primary"
            data-track="join_beta_clicked"
            data-track-destination={cta.testflight ? "testflight" : "signup"}
          >
            Get the beta
            <Arrow />
          </a>
        </div>
        <button className="nav__toggle" type="button" aria-expanded="false" aria-label="Menu">
          <svg width="18" height="18" viewBox="0 0 18 18" aria-hidden="true">
            <path d="M2 5h14M2 13h14" stroke="currentColor" strokeWidth="1.6" strokeLinecap="round" />
          </svg>
        </button>
      </div>
    </header>
  );
}
