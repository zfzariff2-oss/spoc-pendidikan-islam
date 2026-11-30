/** Senarai kelas yang dibenarkan untuk kedua-dua kursus. */

export const T1_CLASSES = [
  "1 AMANAH",
  "1 BUDIMAN",
  "1 CEKAL",
  "1 DAMAI",
  "1 EHSAN",
  "1 FIKRAH",
  "1 GIGIH",
  "1 JUJUR",
  "1 IKHLAS",
  "1 KUKUH",
  "1 MURNI",
] as const;

export const T2_CLASSES = [
  "2 AMANAH",
  "2 BUDIMAN",
  "2 CEKAL",
  "2 DAMAI",
  "2 EHSAN",
  "2 FIKRAH",
  "2 GIGIH",
  "2 JUJUR",
  "2 IKHLAS",
  "2 KUKUH",
  "2 MURNI",
] as const;

export const CLASS_OPTIONS = [...T1_CLASSES, ...T2_CLASSES] as const;

export type ClassOption = (typeof CLASS_OPTIONS)[number];

export type FormLevel = "1" | "2";

export const FORM_OPTIONS: { value: FormLevel; label: string }[] = [
  { value: "1", label: "Tingkatan 1" },
  { value: "2", label: "Tingkatan 2" },
];

/** Kelas bagi satu tingkatan sahaja — memendekkan dropdown. */
export function classesForForm(
  form: FormLevel | "" | null | undefined,
): readonly ClassOption[] {
  if (form === "1") return T1_CLASSES;
  if (form === "2") return T2_CLASSES;
  return [];
}

export function matchesFormAndClass(
  value: string | null | undefined,
  form: FormLevel | "",
  className: string,
): boolean {
  if (!form && !className) return true;
  const normalized = normalizeClassName(value);
  if (!normalized) return false;
  if (form && !normalized.startsWith(`${form} `)) return false;
  if (className && normalized !== normalizeClassName(className)) return false;
  return true;
}

/** Normalkan kelas kepada huruf besar dan satu ruang sahaja. */
export function normalizeClassName(value: string | null | undefined): string {
  return (value ?? "").trim().replace(/\s+/g, " ").toUpperCase();
}

export function isClassOption(value: string | null | undefined): value is ClassOption {
  return (CLASS_OPTIONS as readonly string[]).includes(normalizeClassName(value));
}

/** Awalan tingkatan: "1" untuk Tingkatan 1, "2" untuk Tingkatan 2. */
export function classCoursePrefix(
  value: string | null | undefined,
): "1" | "2" | null {
  const normalized = normalizeClassName(value);
  if (normalized.startsWith("1 ")) return "1";
  if (normalized.startsWith("2 ")) return "2";
  return null;
}
