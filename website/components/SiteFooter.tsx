import { Arrow } from "@/components/SiteHeader";
import { type Campaign, SITE_NAME, TESTFLIGHT_URL, betaCta, showRecorderLink } from "@/lib/site";
import { GUIDE_PAGES } from "@/lib/guideLinks";

// The close and the footer as one last screen, the kit's footer.closing (close-word and footer-dark, dealt):
// row 1 asks for Get the beta once more, then the name set across the page; row 2 the links and the legal lines. `campaign` tags its showrecorder.app link with the page it is
// on.
export function SiteFooter({ campaign, home = false }: { campaign: Campaign; home?: boolean }) {
  const cta = betaCta();
  const at = (id: string) => (home ? `#${id}` : `/#${id}`);
  const ctaHref = cta.testflight || home ? cta.href : `/${cta.href}`;
  return (
    <footer className="footer closing footer--dark ground-inverse site-footer" aria-labelledby="close-h">
      <div className="wrap">
        <div className="closing__cta close--word">
          <div className="section-head--split">
            <div>
              <h2 id="close-h">Get the beta</h2>
              <p className="t-lead">
                {TESTFLIGHT_URL
                  ? `${SITE_NAME} is in testing on iPhone, iPad and Mac. Join the public beta on TestFlight.`
                  : `${SITE_NAME} is in testing on iPhone, iPad and Mac. Leave your email on the home page for the TestFlight invite.`}
              </p>
            </div>
            {cta.testflight && (
              <a
                className="btn btn--primary"
                href={ctaHref}
                data-track="join_beta_clicked"
                data-track-destination="testflight"
              >
                Get the beta
                <Arrow />
              </a>
            )}
          </div>
          <p className="close__word" aria-hidden="true">
            {SITE_NAME}
          </p>
        </div>
        <div className="closing__links">
          <div className="grid">
            <div className="span-6 stack-4">
              <p className="footer__lede">
                Made by the maker of <a href={showRecorderLink("/", campaign)}>ShowRecorder</a>.
              </p>
            </div>
            <nav className="span-6 start-7 footer__cols" aria-label="Footer">
              <div className="footer__col">
                <h3>App</h3>
                <ul>
                  <li>
                    <a href={at("player")}>The player</a>
                  </li>
                  <li>
                    <a href={at("folders")}>Folders</a>
                  </li>
                  <li>
                    <a href={at("mixers")}>Mixers</a>
                  </li>
                </ul>
              </div>
              <div className="footer__col">
                <h3>Guides</h3>
                <ul className="footer-links">
                  {GUIDE_PAGES.map((g) => (
                    <li key={g.href}>
                      <a href={g.href}>{g.footer}</a>
                    </li>
                  ))}
                </ul>
              </div>
              <div className="footer__col">
                <h3>Help</h3>
                <ul className="footer-links">
                  <li>
                    <a href="/support">Support</a>
                  </li>
                  <li>
                    <a href="/privacy">Privacy</a>
                  </li>
                </ul>
              </div>
            </nav>
          </div>
          <div className="footer__legal">
            <p className="legal">
              {SITE_NAME} is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, XR18, MR18,
              X32, M32 and WING are trademarks of their owners and are named only to describe compatibility.
            </p>
            <p className="legal">Copyright 2026 Eric Dahl</p>
          </div>
        </div>
      </div>
    </footer>
  );
}
