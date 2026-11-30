import { assetUrl } from "@/lib/asset";
import {
  CERT_BANNER,
  CERT_BANNER_PATCH,
  CERT_COLORS,
  CERT_HEIGHT,
  CERT_LAYOUT,
  CERT_LAYOUT_T2,
  CERT_WIDTH,
  certificateClassText,
  certificateClassValue,
  certificateNumberText,
  certificateSentence,
  fitPreviewTextSize,
  needsCertificateBannerTitle,
  type CertificateMode,
} from "@/lib/certificateLayout";
import { playClick } from "@/lib/sfx";
import { formatDateMY, upperName } from "@/lib/utils";

/** Nisbah halaman PDF A4 landskap. */
const PAGE_WIDTH = 842;
const PAGE_HEIGHT = 595;
const X_SCALE = PAGE_WIDTH / CERT_WIDTH;
const Y_SCALE = PAGE_HEIGHT / CERT_HEIGHT;

const sx = (value: number) => value * X_SCALE;
const sy = (value: number) => value * Y_SCALE;

export default function CertificatePreview({
  studentName,
  className,
  certificateNumber,
  issuedAt,
  courseTitle,
  templateImage = "sijil-template.png",
  mode = "FULL",
  onDownload,
  downloadPending = false,
}: {
  studentName: string;
  className: string | null;
  certificateNumber: string;
  issuedAt: string;
  courseTitle: string;
  templateImage?: string;
  mode?: CertificateMode;
  onDownload?: () => void;
  downloadPending?: boolean;
}) {
  const isFields = mode === "FIELDS";
  const nameText = upperName(studentName) || "PELAJAR";
  const classText = isFields
    ? certificateClassValue(className)
    : certificateClassText(className);
  const numberText = isFields
    ? certificateNumber
    : certificateNumberText(certificateNumber);
  const dateText = formatDateMY(issuedAt);

  const fullSentence = certificateSentence(courseTitle, issuedAt);
  const usesDefaultTemplate = templateImage === "sijil-template.png";
  const replaceBannerTitle =
    !isFields && usesDefaultTemplate && needsCertificateBannerTitle(courseTitle);
  const bannerTitle = (
    courseTitle.trim() || "SPOC Pendidikan Islam"
  ).toUpperCase();
  const bannerTitleSize = fitPreviewTextSize(
    bannerTitle,
    CERT_BANNER.title.size,
    CERT_BANNER.title.maxWidth,
    0.62,
  );

  const nameSize = fitPreviewTextSize(
    nameText,
    isFields ? CERT_LAYOUT_T2.name.size : CERT_LAYOUT.name.size,
    isFields ? CERT_LAYOUT_T2.name.maxWidth : CERT_LAYOUT.name.maxWidth,
    0.62,
  );
  const classSize = fitPreviewTextSize(
    classText,
    isFields ? CERT_LAYOUT_T2.className.size : CERT_LAYOUT.className.size,
    isFields ? CERT_LAYOUT_T2.className.maxWidth : CERT_LAYOUT.className.maxWidth,
    0.55,
  );
  const sentenceSize = Math.min(
    fitPreviewTextSize(
      fullSentence.line1,
      CERT_LAYOUT.sentenceLine1.size,
      CERT_LAYOUT.sentenceLine1.maxWidth,
      0.472,
    ),
    fitPreviewTextSize(
      fullSentence.line2,
      CERT_LAYOUT.sentenceLine2.size,
      CERT_LAYOUT.sentenceLine2.maxWidth,
      0.48,
    ),
  );
  const numberSize = fitPreviewTextSize(
    numberText,
    isFields ? CERT_LAYOUT_T2.certificateNumber.size : CERT_LAYOUT.certificateNumber.size,
    isFields ? CERT_LAYOUT_T2.certificateNumber.maxWidth : CERT_LAYOUT.certificateNumber.maxWidth,
    0.484,
  );
  const dateSize = fitPreviewTextSize(
    dateText,
    CERT_LAYOUT_T2.date.size,
    CERT_LAYOUT_T2.date.maxWidth,
    0.47,
  );

  const serif = "'Times New Roman', Times, Georgia, serif";
  const sans = "Arial, Helvetica, sans-serif";

  return (
    <div className="certificate-print">
      <div
        className="certificate-sheet relative mx-auto w-full overflow-hidden rounded-xl border border-slate-200 bg-white shadow-[0_24px_60px_-32px_rgba(2,32,71,0.55)]"
        style={{ aspectRatio: `${PAGE_WIDTH} / ${PAGE_HEIGHT}` }}
        role="img"
        aria-label={`Sijil penyertaan ${studentName}${className ? `, kelas ${className}` : ""}, nombor ${certificateNumber}.`}
      >
        <img
          src={assetUrl(templateImage)}
          alt=""
          aria-hidden="true"
          draggable={false}
          className="absolute inset-0 h-full w-full select-none object-fill"
        />
        <svg
          viewBox={`0 0 ${PAGE_WIDTH} ${PAGE_HEIGHT}`}
          preserveAspectRatio="none"
          aria-hidden="true"
          className="pointer-events-none absolute inset-0 h-full w-full"
        >
          {isFields ? (
            <g>
              {/* Nama pelajar pada garis kosong. */}
              <text
                x={sx(CERT_LAYOUT_T2.name.x)}
                y={sy(CERT_LAYOUT_T2.name.baseline)}
                textAnchor="middle"
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(nameSize)}
                fill={CERT_COLORS.navy}
              >
                {nameText}
              </text>

              {/* Nilai kelas selepas label "Kelas:". */}
              <text
                x={sx(CERT_LAYOUT_T2.className.x)}
                y={sy(CERT_LAYOUT_T2.className.baseline)}
                textAnchor="middle"
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(classSize)}
                fill={CERT_COLORS.navy}
              >
                {classText}
              </text>

              {/* Tarikh pada garis kosong dalam ayat. */}
              <text
                x={sx(CERT_LAYOUT_T2.date.x)}
                y={sy(CERT_LAYOUT_T2.date.baseline)}
                textAnchor="middle"
                fontFamily={serif}
                fontStyle="italic"
                fontSize={sx(dateSize)}
                fill={CERT_COLORS.navy}
              >
                {dateText}
              </text>

              {/* Nombor sijil pada reben biru. */}
              <text
                x={sx(CERT_LAYOUT_T2.certificateNumber.x)}
                y={sy(CERT_LAYOUT_T2.certificateNumber.baseline)}
                textAnchor="middle"
                fontFamily={sans}
                fontWeight="700"
                fontSize={sx(numberSize)}
                fill={CERT_COLORS.white}
              >
                {numberText}
              </text>
            </g>
          ) : (
            <g textAnchor="middle">
              {replaceBannerTitle && (
                <g>
                  <image
                    href={assetUrl(CERT_BANNER_PATCH)}
                    x={sx(CERT_BANNER.patch.x)}
                    y={sy(CERT_BANNER.patch.y)}
                    width={sx(CERT_BANNER.patch.width)}
                    height={sy(CERT_BANNER.patch.height)}
                    preserveAspectRatio="none"
                  />
                  <text
                    x={sx(CERT_BANNER.title.x + 2)}
                    y={sy(CERT_BANNER.title.baseline + 3)}
                    fontFamily={serif}
                    fontWeight="700"
                    fontSize={sx(bannerTitleSize)}
                    fill={CERT_COLORS.numberShadow}
                  >
                    {bannerTitle}
                  </text>
                  <text
                    x={sx(CERT_BANNER.title.x)}
                    y={sy(CERT_BANNER.title.baseline)}
                    fontFamily={serif}
                    fontWeight="700"
                    fontSize={sx(bannerTitleSize)}
                    fill={CERT_COLORS.white}
                  >
                    {bannerTitle}
                  </text>
                </g>
              )}

              {/* Nama pelajar: bayang halus + teks navy. */}
              <text
                x={sx(CERT_LAYOUT.name.x + 2)}
                y={sy(CERT_LAYOUT.name.baseline + 3)}
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(nameSize)}
                fill={CERT_COLORS.nameShadow}
              >
                {nameText}
              </text>
              <text
                x={sx(CERT_LAYOUT.name.x)}
                y={sy(CERT_LAYOUT.name.baseline)}
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(nameSize)}
                fill={CERT_COLORS.navy}
              >
                {nameText}
              </text>

              {/* Plak kelas. */}
              <text
                x={sx(CERT_LAYOUT.className.x + 1.5)}
                y={sy(CERT_LAYOUT.className.baseline + 2)}
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(classSize)}
                fill={CERT_COLORS.classShadow}
              >
                {classText}
              </text>
              <text
                x={sx(CERT_LAYOUT.className.x)}
                y={sy(CERT_LAYOUT.className.baseline)}
                fontFamily={serif}
                fontWeight="700"
                fontSize={sx(classSize)}
                fill={CERT_COLORS.navy}
              >
                {classText}
              </text>

              {/* Ayat kursus dan tarikh. */}
              <g
                fontFamily={serif}
                fontStyle="italic"
                fontSize={sx(sentenceSize)}
                fill={CERT_COLORS.sentence}
              >
                <text
                  x={sx(CERT_LAYOUT.sentenceLine1.x + 1.5)}
                  y={sy(CERT_LAYOUT.sentenceLine1.baseline + 2)}
                  fill={CERT_COLORS.sentenceShadow}
                >
                  {fullSentence.line1}
                </text>
                <text
                  x={sx(CERT_LAYOUT.sentenceLine1.x)}
                  y={sy(CERT_LAYOUT.sentenceLine1.baseline)}
                >
                  {fullSentence.line1}
                </text>
                <text
                  x={sx(CERT_LAYOUT.sentenceLine2.x + 1.5)}
                  y={sy(CERT_LAYOUT.sentenceLine2.baseline + 2)}
                  fill={CERT_COLORS.sentenceShadow}
                >
                  {fullSentence.line2Before}
                  <tspan fontWeight="700">{fullSentence.line2Course}</tspan>
                  {fullSentence.line2After}
                </text>
                <text
                  x={sx(CERT_LAYOUT.sentenceLine2.x)}
                  y={sy(CERT_LAYOUT.sentenceLine2.baseline)}
                >
                  {fullSentence.line2Before}
                  <tspan fontWeight="700">{fullSentence.line2Course}</tspan>
                  {fullSentence.line2After}
                </text>
              </g>

              {/* Nombor sijil pada reben biru. */}
              <text
                x={sx(CERT_LAYOUT.certificateNumber.x)}
                y={sy(CERT_LAYOUT.certificateNumber.baseline + 2)}
                fontFamily={sans}
                fontWeight="700"
                fontSize={sx(numberSize)}
                fill={CERT_COLORS.numberShadow}
              >
                {numberText}
              </text>
              <text
                x={sx(CERT_LAYOUT.certificateNumber.x)}
                y={sy(CERT_LAYOUT.certificateNumber.baseline)}
                fontFamily={sans}
                fontWeight="700"
                fontSize={sx(numberSize)}
                fill={CERT_COLORS.white}
              >
                {numberText}
              </text>
            </g>
          )}
        </svg>
      </div>

      <div className="mt-4 flex flex-wrap gap-3 print:hidden">
        <button
          onClick={() => {
            playClick();
            window.print();
          }}
          className="transition-soft rounded-full border-2 border-slate-200 bg-white px-5 py-2.5 text-sm font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
        >
          🖨 CETAK / SIMPAN PDF
        </button>
        {onDownload && (
          <button
            onClick={() => {
              playClick();
              onDownload();
            }}
            disabled={downloadPending}
            className="transition-soft rounded-full bg-forest px-6 py-2.5 text-sm font-bold tracking-wide text-white shadow-lg shadow-forest/25 hover:bg-forest-light disabled:opacity-50"
          >
            {downloadPending ? "Menjana PDF…" : "📥 MUAT TURUN PDF"}
          </button>
        )}
      </div>
    </div>
  );
}
