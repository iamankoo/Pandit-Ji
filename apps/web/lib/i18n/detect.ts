// Which language a typed question is in, so the answer request can say so. There is no language
// switch for the AI: this is read from the text itself.

export type QuestionLanguage = "EN" | "HI" | "HG";

const HINGLISH_WORDS = new Set(
  (
    "kya kab kaise kyun kyon mera meri mere mujhe hai hain hoga hogi honge kaun kahan aur nahi " +
    "nahin shaadi shadi naukri padhai paisa rishta pyaar pyar bataiye batao kundli dasha abhi " +
    "kitna kitni accha acha theek liye saal mahina wala wali raha rahi karein karu karun"
  ).split(" "),
);

export function detectLanguage(text: string): QuestionLanguage {
  if (/[ऀ-ॿ]/.test(text)) return "HI";
  const words = text.toLowerCase().match(/[a-z]+/g) ?? [];
  const hits = words.filter((w) => HINGLISH_WORDS.has(w)).length;
  return hits >= 2 || (hits === 1 && words.length <= 4) ? "HG" : "EN";
}
