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

  return (
    <div className="min-h-dvh">
      <header className="sticky top-0 z-10 border-b border-slate-200 bg-white/90 backdrop-blur dark:border-slate-800 dark:bg-slate-950/90">
        <div className="mx-auto flex max-w-4xl items-center gap-4 px-4 py-2.5">
          <span className="text-base font-semibold tracking-tight">Recall</span>

          <nav className="flex items-center gap-1">
            {LINKS.map((link) => (
              <NavLink
                key={link.to}
                to={link.to}
                end={link.end}
                className={({ isActive }) =>
                  `tap inline-flex items-center rounded-lg px-3 text-sm ${
                    isActive
                      ? "bg-brand-50 font-medium text-brand-700 dark:bg-brand-900/40 dark:text-brand-200"
                      : "muted hover:bg-slate-100 dark:hover:bg-slate-900"
                  }`
                }
              >
                {link.label}
              </NavLink>
            ))}
          </nav>

          <div className="ml-auto flex items-center gap-2">
            <button type="button" onClick={toggle}
                    aria-label={theme === "dark" ? "Switch to light theme" : "Switch to dark theme"}
                    className="tap inline-flex items-center justify-center rounded-lg px-2 text-sm muted hover:bg-slate-100 dark:hover:bg-slate-900">
              {theme === "dark" ? "Light" : "Dark"}
            </button>
            <div className="hidden text-right sm:block">
              <p className="text-xs font-medium leading-tight">{user?.name}</p>
              <p className="text-2xs leading-tight muted">{user?.organisation.name}</p>
            </div>
            <button type="button" onClick={signOut}
                    className="tap inline-flex items-center rounded-lg px-3 text-sm muted hover:bg-slate-100 dark:hover:bg-slate-900">
              Sign out
            </button>
          </div>
        </div>
      </header>

      <main className="mx-auto max-w-4xl px-4 py-6">
        <Outlet />
      </main>
    </div>
  );
}
