import { createContext, useCallback, useContext, useMemo, useState, type ReactNode } from "react";

const STORAGE_KEY = "__clerk_test_user";

type ClerkContextValue = {
  userId: string | null;
  signIn: (id: string) => void;
  signOut: () => void;
  getToken: () => Promise<string | null>;
};

const ClerkContext = createContext<ClerkContextValue | null>(null);

function useClerkContext() {
  const ctx = useContext(ClerkContext);
  if (!ctx) {
    throw new Error("Must be used within ClerkProvider");
  }
  return ctx;
}

export function ClerkProvider({ children }: { publishableKey?: string; children: ReactNode }) {
  const [userId, setUserId] = useState<string | null>(() => {
    try {
      return window.localStorage.getItem(STORAGE_KEY);
    } catch {
      return null;
    }
  });

  const signIn = useCallback((id: string) => {
    const trimmed = id.trim() || "user_browser_1";
    window.localStorage.setItem(STORAGE_KEY, trimmed);
    setUserId(trimmed);
  }, []);

  const signOut = useCallback(() => {
    window.localStorage.removeItem(STORAGE_KEY);
    setUserId(null);
  }, []);

  const getToken = useCallback(async () => {
    return userId ? `test-token:${userId}` : null;
  }, [userId]);

  const value = useMemo(
    () => ({ userId, signIn, signOut, getToken }),
    [userId, signIn, signOut, getToken]
  );

  return <ClerkContext.Provider value={value}>{children}</ClerkContext.Provider>;
}

export function Show({ when, children }: { when: "signed-in" | "signed-out"; children: ReactNode }) {
  const { userId } = useClerkContext();
  if (when === "signed-in" && userId) return <>{children}</>;
  if (when === "signed-out" && !userId) return <>{children}</>;
  return null;
}

export function useAuth() {
  const { userId, getToken } = useClerkContext();
  return { isLoaded: true, isSignedIn: Boolean(userId), userId, getToken };
}

export function SignIn() {
  const { signIn } = useClerkContext();
  const [inputId, setInputId] = useState("user_browser_1");

  return (
    <form
      data-testid="clerk-sign-in"
      onSubmit={(e) => {
        e.preventDefault();
        signIn(inputId);
      }}
    >
      <label htmlFor="clerk-sign-in-user-id">Test user ID</label>
      <input
        id="clerk-sign-in-user-id"
        name="test_user_id"
        type="text"
        aria-label="Test user ID"
        value={inputId}
        onChange={(e) => setInputId(e.target.value)}
      />
      <button type="submit">Continue with test account</button>
    </form>
  );
}

export function SignUp() {
  const { signIn } = useClerkContext();
  const [inputId, setInputId] = useState("user_browser_new");

  return (
    <form
      data-testid="clerk-sign-up"
      onSubmit={(e) => {
        e.preventDefault();
        signIn(inputId);
      }}
    >
      <label htmlFor="clerk-sign-up-user-id">Test user ID</label>
      <input
        id="clerk-sign-up-user-id"
        name="test_user_id"
        type="text"
        aria-label="Test user ID"
        value={inputId}
        onChange={(e) => setInputId(e.target.value)}
      />
      <button type="submit">Create test account</button>
    </form>
  );
}

export function UserButton() {
  const { userId, signOut } = useClerkContext();

  return (
    <div data-testid="clerk-user-button">
      <span>{userId}</span>
      <button type="button" onClick={signOut}>
        Sign out
      </button>
    </div>
  );
}
