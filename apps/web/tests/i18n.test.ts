// @vitest-environment node
import { readdirSync, readFileSync, statSync } from "node:fs";
import { join } from "node:path";

import { describe, expect, it } from "vitest";

import { hasMessage, parseLocale, termName, translate } from "@/lib/i18n/core";
import { detectLanguage } from "@/lib/i18n/detect";
import messages from "@/lib/i18n/messages.json";

function sources(dir: string): string[] {
  return readdirSync(dir).flatMap((name) => {
    const path = join(dir, name);
    if (statSync(path).isDirectory()) return sources(path);
    return /\.tsx?$/.test(name) ? [path] : [];
  });
}

describe("translations", () => {
  const entries = Object.entries(messages as Record<string, string[]>);

  it("has all three languages with matching placeholders for every key", () => {
    const placeholders = (text: string) => (text.match(/\{[a-z]+\}/g) ?? []).sort().join();
    for (const [key, texts] of entries) {
      expect(texts, key).toHaveLength(3);
      expect(
        texts.every((x) => x.trim().length > 0),
        key,
      ).toBe(true);
      expect(new Set(texts.map(placeholders)).size, key).toBe(1);
    }
  });

  it("writes Hindi in Devanagari and Hinglish in Latin script", () => {
    for (const [key, [, , hinglish]] of entries) {
      expect(/[ऀ-ॿ]/.test(hinglish!), key).toBe(false);
    }
    expect(translate("hi", "nav.kundli")).toBe("कुंडली");
  });

  it("defines every literal key the app uses", () => {
    const used = new Set<string>();
    for (const file of ["app", "components", "lib"].flatMap(sources)) {
      const text = readFileSync(file, "utf8");
      for (const match of text.matchAll(/\bt\("([a-zA-Z]+\.[A-Za-z0-9_.]+)"/g)) used.add(match[1]!);
      for (const match of text.matchAll(
        /"((?:nav|error|state|kundli|compat|muhurta|common|privacy|terms|onb)\.[A-Za-z0-9_.]+)"/g,
      )) {
        used.add(match[1]!);
      }
    }
    expect(used.size).toBeGreaterThan(100);
    expect([...used].filter((key) => !hasMessage(key))).toEqual([]);
  });

  it("names engine identifiers and leaves unknown ones readable", () => {
    expect(termName("hi", "aries")).toBe("मेष");
    expect(termName("en", "purva_phalguni")).toBe("Purva Phalguni");
    expect(termName("en", "jyeshtha", "month")).toBe("Jyaishtha");
    expect(termName("en", "something_new")).toBe("Something New");
    expect(termName("en", null)).toBe("—");
    expect(parseLocale("hinglish")).toBe("hg");
    expect(parseLocale("fr")).toBe("en");
  });

  it("reads the language of a question from its text", () => {
    expect(detectLanguage("How is my career looking?")).toBe("EN");
    expect(detectLanguage("मेरा करियर कैसा रहेगा?")).toBe("HI");
    expect(detectLanguage("Meri shaadi kab hogi?")).toBe("HG");
    expect(detectLanguage("career कैसा है")).toBe("HI");
  });
});
