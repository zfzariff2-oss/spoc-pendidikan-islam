import { formatDateMY } from "./utils";

/** Saiz asal templat sijil (Sijil Baru.png). */
export const CERT_WIDTH = 1536;
export const CERT_HEIGHT = 1024;

/** Warna teks dinamik yang meniru teks asal templat. */
export const CERT_COLORS = {
  navy: "#04163d",
  sentence: "#060921",
  white: "#ffffff",
  nameShadow: "#a9b8ca",
  classShadow: "#9eb2c8",
  sentenceShadow: "#b9c4d4",
  numberShadow: "#073f68",
} as const;

/**
 * Kedudukan baseline (dalam unit imej 1536 x 1024) dan saiz teks asas.
 * Nilai saiz dipilih supaya lebar teks contoh asal hampir sama dengan templat.
 */
export const CERT_LAYOUT = {
  name: { x: 768, baseline: 598, maxWidth: 885, size: 64.5 },
  className: { x: 768, baseline: 674, maxWidth: 330, size: 33.6 },
  sentenceLine1: { x: 768, baseline: 731.5, maxWidth: 900, size: 35 },
  sentenceLine2: { x: 768, baseline: 768.5, maxWidth: 900, size: 35 },
  certificateNumber: { x: 768, baseline: 838.5, maxWidth: 345, size: 28.2 },
} as const;

/**
 * Susun atur untuk templat Ketaatan Malaikat yang sudah mempunyai teks statik.
 * Hanya ruang nama, kelas, tarikh dan nombor sijil perlu diisi.
 */
export const CERT_LAYOUT_T2 = {
  name: { x: 768, baseline: 602, maxWidth: 880, size: 46 },
  className: { x: 825, baseline: 654, maxWidth: 200, size: 26 },
  date: { x: 1007, baseline: 754, maxWidth: 200, size: 20 },
  certificateNumber: { x: 935, baseline: 825, maxWidth: 230, size: 22 },
} as const;

export type CertificateMode = "FULL" | "FIELDS";

/**
 * Templat T1 mempunyai tajuk kursus tercetak pada reben biru. Untuk kursus
 * lain yang menggunakan templat yang sama, tampal kawasan teks asal dengan
 * jalur latar (PNG telus) dan lukis semula tajuk kursus semasa.
 */
export const CERT_BANNER_PATCH = "sijil-banner-patch.png";

export const CERT_BANNER = {
  patch: { x: 514, y: 406, width: 612, height: 64 },
  // Pusatkan tajuk pada pusat reben (bukan pusat helaian) supaya teks tidak
  // masuk ke kawasan ikon masjid di sebelah kiri.
  title: { x: 820, baseline: 455, maxWidth: 580, size: 48 },
  templateCourseTitle: "Solat Mercu Kejayaan",
} as const;

export function needsCertificateBannerTitle(courseTitle: string): boolean {
  return (
    courseTitle.trim().toLowerCase() !==
    CERT_BANNER.templateCourseTitle.toLowerCase()
  );
}

export function certificateClassValue(className: string | null | undefined): string {
  const value = className?.trim();
  return value || "—";
}

export function certificateClassText(className: string | null | undefined): string {
  const value = className?.trim();
  return `Kelas: ${value || "—"}`;
}

export function certificateNumberText(certificateNumber: string): string {
  return `No. Sijil: ${certificateNumber}`;
}

export function certificateSentence(courseTitle: string, issuedAt: string) {
  const date = formatDateMY(issuedAt);
  return {
    line1: "Telah berjaya menamatkan kursus SPOC Pendidikan Islam",
    line2Before: "bertajuk ",
    line2Course: courseTitle,
    line2After: ` pada ${date}.`,
    line2: `bertajuk ${courseTitle} pada ${date}.`,
  };
}

/**
 * Anggaran lebar untuk pratonton SVG sahaja. PDF menggunakan metrik font sebenar.
 * `avgCharWidth` ialah lebar purata setiap aksara dalam unit em.
 */
export function fitPreviewTextSize(
  text: string,
  baseSize: number,
  maxWidth: number,
  avgCharWidth: number,
): number {
  const estimated = Math.max(1, text.length) * avgCharWidth * baseSize;
  if (estimated <= maxWidth) return baseSize;
  return Math.max(12, (maxWidth / (Math.max(1, text.length) * avgCharWidth)));
}
