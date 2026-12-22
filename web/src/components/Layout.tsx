import { useState } from "react";
import { NavLink, Outlet } from "react-router-dom";
import { useAuth } from "../auth/useAuth";
import { applyTheme, storedTheme } from "../theme";
import type { Theme } from "../theme";

const LINKS = [
  { to: "/", label: "Today", end: true },
  { to: "/courses", label: "Courses", end: false },
];

export default function Layout() {
  const { user, signOut } = useAuth();
  const [theme, setTheme] = useState<Theme>(storedTheme);

  const toggle = () => {
    const next: Theme = theme === "dark" ? "light" : "dark";
    applyTheme(next);
    setTheme(next);
  };

  const initials = (user?.name ?? "")
    .split(" ").map((p) => p[0]).slice(0, 2).join("").toUpperCase();

  return (
    <div className="app-wash min-h-dvh">
      <header className="sticky top-0 z-20 border-b border-slate-200/80 bg-slate-50/80 backdrop-blur-xl dark:border-white/10 dark:bg-slate-950/70">
        <div className="mx-auto flex max-w-5xl items-center gap-5 px-5 py-3">
          <div className="flex items-center gap-2.5">
            <span className="grid h-8 w-8 place-items-center rounded-lg bg-gradient-to-br from-brand-400 to-brand-600 text-sm font-bold text-white shadow-sm">
              R
            </span>
            <span className="text-[0.9375rem] font-semibold tracking-tight">Recall</span>
          </div>

          <nav className="flex items-center gap-1">
            {LINKS.map((link) => (
              <NavLink
                key={link.to}
                to={link.to}
                end={link.end}
                className={({ isActive }) =>
                  `tap inline-flex items-center rounded-lg px-3.5 text-sm transition-colors ${
                    isActive
                      ? "bg-white font-medium text-brand-700 shadow-sm dark:bg-white/10 dark:text-brand-300"
                      : "muted hover:bg-white/60 dark:hover:bg-white/5"
                  }`
                }
              >
                {link.label}
              </NavLink>
            ))}
          </nav>

          <div className="ml-auto flex items-center gap-2">
            <button
              type="button"
              onClick={toggle}
              aria-label={theme === "dark" ? "Switch to light theme" : "Switch to dark theme"}
              className="tap grid place-items-center rounded-lg px-2.5 muted transition-colors hover:bg-white/60 dark:hover:bg-white/5"
            >
              {theme === "dark" ? <SunIcon /> : <MoonIcon />}
            </button>

            <div className="hidden items-center gap-2.5 sm:flex">
              <div className="text-right leading-tight">
                <p className="text-xs font-medium">{user?.name}</p>
                <p className="text-[0.6875rem] muted">{user?.organisation.name}</p>
              </div>
              <span className="grid h-8 w-8 place-items-center rounded-full bg-slate-200 text-[0.6875rem] font-semibold text-slate-600 dark:bg-white/10 dark:text-slate-300">
                {initials}
              </span>
            </div>

            <button
              type="button"
              onClick={signOut}
              className="tap inline-flex items-center rounded-lg px-3 text-sm muted transition-colors hover:bg-white/60 dark:hover:bg-white/5"
            >
              Sign out
            </button>
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-5xl px-5 py-7">
        <Outlet />
      </main>
    </div>
  );
}

function SunIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor"
         strokeWidth="2" strokeLinecap="round" aria-hidden="true">
      <circle cx="12" cy="12" r="4" />
      <path d="M12 2v2M12 20v2M4.9 4.9l1.4 1.4M17.7 17.7l1.4 1.4M2 12h2M20 12h2M4.9 19.1l1.4-1.4M17.7 6.3l1.4-1.4" />
    </svg>
  );
}

function MoonIcon() {
  return (
    <svg width="17" height="17" viewBox="0 0 24 24" fill="none" stroke="currentColor"
         strokeWidth="2" strokeLinecap="round" strokeLinejoin="round" aria-hidden="true">
      <path d="M21 12.8A9 9 0 1 1 11.2 3a7 7 0 0 0 9.8 9.8z" />
    </svg>
  );
}
