import { createContext } from "react";
import type { User } from "../api/types";

export interface AuthValue {
  user: User | null;
  loading: boolean;
  signIn: (email: string, password: string) => Promise<void>;
  signOut: () => void;
}

// The context lives in its own module so the provider file exports only a
// component. Mixing components and plain values in one module breaks Vite's
// fast refresh, which is a small cost paid on every save.
export const AuthContext = createContext<AuthValue | null>(null);
