import { SITE_NAME, betaCta } from "@/lib/site";

// The header on every page: the name, and Get the beta. On the home page the button scrolls to the sign-up; on
// another page it goes to the home page's sign-up (or to TestFlight, once there is a public link).
export function SiteHeader({ home = false }: { home?: boolean }) {
  const cta = betaCta();
  const href = cta.testflight || home ? cta.href : `/${cta.href}`;
  return (
    <header className="site-header">
      <div className="wrap header-inner">
        <a href="/" className="brand">
          {/* eslint-disable-next-line @next/next/no-img-element */}
          <img src="/images/app-icon-256.png" width={32} height={32} alt="" />
          <span>{SITE_NAME}</span>
        </a>
        <a
          href={href}
          className="button button--small"
          data-track="join_beta_clicked"
          data-track-destination={cta.testflight ? "testflight" : "signup"}
        >
          Get the beta
        </a>
      </div>
    </header>
  );
}
