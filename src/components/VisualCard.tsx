import { useEffect, useRef, useState } from "react";
import type { VisualCardData } from "@/content/ketaatanMalaikat";
import { assetUrl } from "@/lib/asset";
import { cn } from "@/lib/utils";

function isExternal(src: string): boolean {
  return /^(https?:|data:|blob:)/i.test(src);
}

function imageSrc(src: string): string {
  return isExternal(src) ? src : assetUrl(src);
}

function Placeholder({
  card,
  showPath,
}: {
  card: VisualCardData;
  showPath: boolean;
}) {
  return (
    <div
      className="relative flex aspect-[2/3] w-full flex-col items-center justify-center overflow-hidden rounded-3xl border border-forest/15 bg-gradient-to-br from-forest-dark via-forest to-forest-light px-6 py-10 text-center text-white"
      role="img"
      aria-label={`Imej belum dimuatkan: ${card.title}`}
    >
      <span
        aria-hidden
        className="pointer-events-none absolute inset-0 opacity-20"
        style={{
          backgroundImage:
            "radial-gradient(circle at 20% 15%, rgba(246,196,83,0.55), transparent 32%), radial-gradient(circle at 80% 80%, rgba(37,181,124,0.45), transparent 38%), repeating-linear-gradient(45deg, rgba(255,255,255,0.08) 0 1px, transparent 1px 18px)",
        }}
      />
      <span aria-hidden className="relative text-5xl">🕌</span>
      <p className="font-display relative mt-4 max-w-[16rem] text-2xl font-extrabold leading-tight">
        {card.title}
      </p>
      <p className="relative mt-2 max-w-[16rem] text-xs font-medium leading-5 text-white/70">
        {card.sentence}
      </p>
      <span className="relative mt-5 rounded-full bg-white/15 px-3 py-1 text-[10px] font-bold uppercase tracking-[0.18em] text-white/80">
        Imej belum dimuatkan
      </span>
      {showPath && (
        <code className="relative mt-3 max-w-full break-all rounded-xl bg-black/20 px-3 py-2 text-[10px] text-white/60">
          {card.image.split("/").pop()}
        </code>
      )}
    </div>
  );
}

export default function VisualCard({
  card,
  className,
  priority = false,
  showInfo = false,
  showPath = false,
  onActivate,
  active = false,
}: {
  card: VisualCardData;
  className?: string;
  priority?: boolean;
  /** Papar tajuk/ayat di bawah imej — untuk halaman pratonton. */
  showInfo?: boolean;
  /** Papar laluan fail dalam placeholder — untuk halaman pratonton. */
  showPath?: boolean;
  onActivate?: () => void;
  active?: boolean;
}) {
  const [failed, setFailed] = useState(false);
  const [loaded, setLoaded] = useState(false);
  const imgRef = useRef<HTMLImageElement | null>(null);

  useEffect(() => {
    setFailed(false);
    setLoaded(false);
  }, [card.image]);

  useEffect(() => {
    const img = imgRef.current;
    if (img?.complete && img.naturalWidth > 0) setLoaded(true);
  }, [card.image]);

  const clickable = typeof onActivate === "function";
  const Wrapper = clickable ? "button" : "figure";

  return (
    <Wrapper
      type={clickable ? "button" : undefined}
      onClick={onActivate}
      className={cn(
        "group mx-auto block w-full max-w-xl text-left",
        clickable && "cursor-pointer",
        className,
      )}
      aria-label={clickable ? `Buka ${card.title}` : undefined}
    >
      <div
        className={cn(
          "relative overflow-hidden rounded-3xl border bg-white shadow-[0_18px_40px_-24px_rgba(11,122,112,0.35)] transition-soft",
          active ? "border-forest/40 ring-2 ring-forest/20" : "border-forest/10",
          clickable && "group-hover:-translate-y-0.5 group-hover:shadow-[0_24px_50px_-24px_rgba(11,122,112,0.45)]",
        )}
      >
        {failed || !card.image ? (
          <Placeholder card={card} showPath={showPath} />
        ) : (
          <>
            {!loaded && (
              <div className="absolute inset-0 animate-pulse bg-gradient-to-br from-forest/10 via-white to-sand/20" />
            )}
            <img
              ref={imgRef}
              src={imageSrc(card.image)}
              alt={card.imageAlt}
              width={1024}
              height={1536}
              loading={priority ? "eager" : "lazy"}
              decoding="async"
              onLoad={() => setLoaded(true)}
              onError={() => setFailed(true)}
              className={cn(
                "block h-auto w-full transition-opacity duration-500",
                loaded ? "opacity-100" : "opacity-0",
              )}
            />
          </>
        )}
      </div>

      {showInfo && (
        <figcaption className="mt-4 space-y-2 px-1">
          <div className="flex flex-wrap items-center gap-2">
            <span className="rounded-full bg-forest/10 px-3 py-1 text-[10px] font-bold uppercase tracking-[0.16em] text-forest">
              {card.kind === "QUOTE" ? "Dalil" : card.kind === "SUMMARY" ? "Rumusan" : "Nota"}
            </span>
            {card.source && (
              <span className="text-[11px] font-semibold text-slate-500">{card.source}</span>
            )}
          </div>
          <p className="font-display text-lg font-extrabold text-slate-900">{card.title}</p>
          <p className="text-sm leading-6 text-slate-600">{card.sentence}</p>
          {card.arabic && (
            <div className="rounded-2xl border border-sun/40 bg-sun-light/50 px-4 py-3">
              <p className="arabic-text text-right text-lg leading-9 text-slate-900" lang="ar" dir="rtl">
                {card.arabic}
              </p>
              {card.translation && (
                <p className="mt-2 text-xs leading-5 text-slate-600">{card.translation}</p>
              )}
            </div>
          )}
        </figcaption>
      )}
    </Wrapper>
  );
}
