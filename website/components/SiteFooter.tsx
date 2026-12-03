import { type Campaign, showRecorderLink } from "@/lib/site";

// The footer on every page. `campaign` tags its showrecorder.app link with the page it is on.
export function SiteFooter({ campaign }: { campaign: Campaign }) {
  return (
    <footer className="site-footer">
      <div className="wrap">
        <p>
          Made by the maker of <a href={showRecorderLink("/", campaign)}>ShowRecorder</a>.
        </p>
        <nav aria-label="Footer">
          <ul className="footer-links">
            <li>
              <a href="/privacy">Privacy</a>
            </li>
            <li>
              <a href="/support">Support</a>
            </li>
            <li>
              <a href="/virtual-soundcheck">Virtual soundcheck guide</a>
            </li>
          </ul>
        </nav>
        <p className="legal">
          SoundcheckPlayer is not affiliated with or endorsed by Behringer, Midas or Music Tribe. X Air, XR18 and MR18
          are trademarks of their owners and are named only to describe compatibility.
        </p>
        <p className="legal">Copyright 2026 Eric Dahl</p>
      </div>
    </footer>
  );
}
