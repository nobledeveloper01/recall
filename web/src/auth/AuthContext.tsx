import { useEffect, useState } from "react";
import type { ReactNode } from "react";
import { api, token } from "../api/client";
import type { User } from "../api/types";
import { AuthContext } from "./context";

export function AuthProvider({ children }: { children: ReactNode }) {
  const [user, setUser] = useState<User | null>(null);
  const [loading, setLoading] = useState(() => token.get() !== null);

  // Synchronising with an external system — the server — which is what an
  // effect is for. A stored token may have been revoked since it was issued:
  // the password changed, or the account was deactivated. Having a token is
  // not the same as having a session, so ask.
  useEffect(() => {
    if (!token.get()) return;

    let cancelled = false;
    api.me()
      .then(({ user }) => { if (!cancelled) setUser(user); })
      .catch(() => token.clear())
      .finally(() => { if (!cancelled) setLoading(false); });

    return () => { cancelled = true; };
  }, []);

  const signIn = async (email: string, password: string) => {
    const result = await api.signIn(email, password);
    token.set(result.token);
    setUser(result.user);
  };

  const signOut = () => {
    token.clear();
    setUser(null);
  };

  return (
    <AuthContext value={{ user, loading, signIn, signOut }}>
      {children}
    </AuthContext>
  );
}
