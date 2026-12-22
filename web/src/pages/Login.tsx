import { useState } from "react";
import { useAuth } from "../auth/useAuth";

export default function Login() {
  const { signIn } = useAuth();
  const [email, setEmail] = useState("");
  const [password, setPassword] = useState("");
  const [error, setError] = useState<string | null>(null);
  const [busy, setBusy] = useState(false);

  const submit = async (event: React.FormEvent) => {
    event.preventDefault();
    setBusy(true);
    setError(null);
    try {
      await signIn(email, password);
    } catch {
      // The server deliberately answers the same way for an unknown address and
      // a wrong password, so this message has to be just as unspecific.
      setError("That email address and password do not match an account.");
    } finally {
      setBusy(false);
    }
  };

  return (
    <div className="app-wash flex min-h-dvh items-center justify-center p-5">
      <div className="w-full max-w-sm">
        <div className="mb-7 text-center">
          <span className="mx-auto grid h-12 w-12 place-items-center rounded-xl bg-gradient-to-br from-brand-400 to-brand-600 text-lg font-bold text-white shadow-sm">
            R
          </span>
          <h1 className="mt-4 text-2xl font-semibold tracking-tight">Recall</h1>
          <p className="mt-1.5 text-sm muted">What you still know, not what you clicked.</p>
        </div>

        <form onSubmit={submit} className="card p-6">
          <div>
            <label className="label-sm" htmlFor="email">Email</label>
            <input
              id="email" type="email" autoComplete="username" required
              value={email} onChange={(e) => setEmail(e.target.value)}
              placeholder="you@firm.com"
              className="field"
            />
          </div>

          <div className="mt-4">
            <label className="label-sm" htmlFor="password">Password</label>
            <input
              id="password" type="password" autoComplete="current-password" required
              value={password} onChange={(e) => setPassword(e.target.value)}
              placeholder="••••••••••••"
              className="field"
            />
          </div>

          {error && (
            <p role="alert"
               className="mt-4 rounded-lg border border-rose-200 bg-rose-50 px-3.5 py-2.5 text-sm text-rose-700 dark:border-rose-500/25 dark:bg-rose-500/10 dark:text-rose-300">
              {error}
            </p>
          )}

          <button type="submit" disabled={busy} className="btn-primary mt-5 w-full">
            {busy ? "Signing in…" : "Sign in"}
          </button>
        </form>

        <div className="mt-4 rounded-xl border border-dashed border-slate-300 px-4 py-3 dark:border-white/10">
          <p className="text-[0.625rem] font-semibold uppercase tracking-[0.08em] muted">
            Demo accounts
          </p>
          <ul className="mt-2 space-y-1 text-xs muted">
            <li><code className="font-mono text-slate-700 dark:text-slate-300">admin@lagos-advisory.test</code> — sees drafts</li>
            <li><code className="font-mono text-slate-700 dark:text-slate-300">learner5@lagos-advisory.test</code> — behind on reviews</li>
            <li><code className="font-mono text-slate-700 dark:text-slate-300">learner1@lagos-advisory.test</code> — fully current</li>
          </ul>
          <p className="mt-2 text-xs muted">
            Password <code className="font-mono text-slate-700 dark:text-slate-300">demo-password</code>
          </p>
        </div>
      </div>
    </div>
  );
}
