"use client";

import {
  createContext,
  useCallback,
  useContext,
  useEffect,
  useMemo,
  useState,
  type ReactNode,
} from "react";

import { useI18n } from "@/components/i18n";
import { ErrorState, Loading } from "@/components/ui";
import { useResource } from "@/components/use-resource";
import type { BirthProfile, Page, User } from "@/lib/api/types";
import { parseLocale } from "@/lib/i18n/core";

interface AppData {
  user: User;
  profiles: BirthProfile[];
  profile: BirthProfile | null;
  selectProfile: (id: string) => void;
  reloadProfiles: () => void;
  reloadUser: () => void;
}

const Context = createContext<AppData | null>(null);
const SELECTED = "pj_profile";

export function AppProvider({ children }: { children: ReactNode }) {
  const me = useResource<User>("users/me");
  const list = useResource<Page<BirthProfile>>("birth-profiles?limit=100");
  const [selected, setSelected] = useState<string | null>(null);
  const { setLocale } = useI18n();

  // Only the profile's identifier is remembered, and only for this browser tab.
  useEffect(() => {
    // eslint-disable-next-line react-hooks/set-state-in-effect -- reading storage after mount
    setSelected(window.sessionStorage.getItem(SELECTED));
  }, []);
  const selectProfile = useCallback((id: string) => {
    window.sessionStorage.setItem(SELECTED, id);
    setSelected(id);
  }, []);

  // The saved interface language follows the account to a new device.
  const saved = me.data?.locale;
  useEffect(() => {
    if (saved) setLocale(parseLocale(saved));
  }, [saved, setLocale]);

  // Keep showing the last data while a reload is in progress, so screens do not flash.
  const [kept, setKept] = useState<{ user: User | null; profiles: BirthProfile[] | null }>({
    user: null,
    profiles: null,
  });
  if (me.data && me.data !== kept.user) setKept((k) => ({ ...k, user: me.data }));
  if (list.data && list.data.items !== kept.profiles) {
    setKept((k) => ({ ...k, profiles: list.data!.items }));
  }

  const value = useMemo<AppData | null>(() => {
    if (!kept.user || !kept.profiles) return null;
    return {
      user: kept.user,
      profiles: kept.profiles,
      profile: kept.profiles.find((p) => p.id === selected) ?? kept.profiles[0] ?? null,
      selectProfile,
      reloadProfiles: list.reload,
      reloadUser: me.reload,
    };
  }, [kept, selected, selectProfile, list.reload, me.reload]);

  if (value) return <Context.Provider value={value}>{children}</Context.Provider>;
  const error = me.error ?? list.error;
  return (
    <div className="mx-auto max-w-xl p-6">
      {error ? (
        <ErrorState
          error={error}
          onRetry={() => {
            me.reload();
            list.reload();
          }}
        />
      ) : (
        <Loading />
      )}
    </div>
  );
}

export function useApp(): AppData {
  const value = useContext(Context);
  if (!value) throw new Error("useApp needs an AppProvider");
  return value;
}

/** For the preview and tests: provide the data directly. */
export const AppDataProvider = Context.Provider;
