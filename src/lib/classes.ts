/** Senarai kelas yang dibenarkan untuk kedua-dua kursus. */

const T1_CLASSES = [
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

const T2_CLASSES = [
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
