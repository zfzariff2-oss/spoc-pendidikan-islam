import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import VisualCard from "@/components/VisualCard";
import {
  KETAATAN_MALAIKAT_MODULES,
  type VisualCardData,
} from "@/content/ketaatanMalaikat";
import { assetUrl } from "@/lib/asset";
import { cn } from "@/lib/utils";

function copyText(text: string) {
  if (navigator.clipboard?.writeText) {
    return navigator.clipboard.writeText(text);
  }
  return Promise.reject(new Error("Clipboard tidak tersedia"));
}

function CopyButton({ value, label = "Salin" }: { value: string; label?: string }) {
  const [copied, setCopied] = useState(false);

  useEffect(() => {
    if (!copied) return;
    const timer = window.setTimeout(() => setCopied(false), 1800);
    return () => window.clearTimeout(timer);
  }, [copied]);

  return (
    <button
      type="button"
      onClick={async () => {
        try {
          await copyText(value);
          setCopied(true);
        } catch {
          setCopied(false);
        }
      }}
      className="transition-soft inline-flex items-center gap-1.5 rounded-full border border-forest/20 bg-white px-3 py-1.5 text-[11px] font-bold text-forest hover:border-forest/40 hover:bg-forest/5"
    >
      <span aria-hidden>{copied ? "✅" : "📋"}</span>
      {copied ? "Disalin" : label}
    </button>
  );
}

function coverAsCard(moduleIndex: number): VisualCardData {
  const module = KETAATAN_MALAIKAT_MODULES[moduleIndex];
  return {
    id: `${module.id}-cover`,
    title: `Kulit ${module.num}`,
    sentence: module.description,
    image: module.coverImage,
    imageAlt: module.coverAlt,
    kind: "TEXT",
    source: module.num,
    transcript: module.description,
  };
}

export default function VisualPreviewPage() {
  const [moduleIndex, setModuleIndex] = useState(0);
  const [itemIndex, setItemIndex] = useState(0);

  const module = KETAATAN_MALAIKAT_MODULES[moduleIndex];
  const items = useMemo(
    () => [coverAsCard(moduleIndex), ...module.cards],
    [moduleIndex, module.cards],
  );
  const item = items[Math.min(itemIndex, items.length - 1)];
  const isCover = itemIndex === 0;

  useEffect(() => {
    document.title = "Pratonton Visual — Ketaatan Malaikat";
    return () => {
      document.title = "SPOC Pendidikan Islam";
    };
  }, []);

  useEffect(() => {
    setItemIndex(0);
  }, [moduleIndex]);

  useEffect(() => {
    function onKey(event: KeyboardEvent) {
      if (event.key === "ArrowLeft") {
        setItemIndex((i) => Math.max(0, i - 1));
      } else if (event.key === "ArrowRight") {
        setItemIndex((i) => Math.min(items.length - 1, i + 1));
      }
    }
    window.addEventListener("keydown", onKey);
    return () => window.removeEventListener("keydown", onKey);
  }, [items.length]);

  const totalImages = KETAATAN_MALAIKAT_MODULES.length * 6;
  const moduleOffset = KETAATAN_MALAIKAT_MODULES.slice(0, moduleIndex).reduce(
    (sum, m) => sum + m.cards.length + 1,
    0,
  );
  const currentNumber = moduleOffset + itemIndex + 1;

  return (
    <div className="min-h-screen bg-[#f6faf9]">
      <header className="border-b border-forest/10 bg-white/90 backdrop-blur-md">
        <div className="mx-auto flex w-full max-w-6xl flex-wrap items-center justify-between gap-3 px-4 py-4 sm:px-6">
          <div>
            <span className="inline-flex items-center gap-2 rounded-full bg-sun-light px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.2em] text-sand-dark">
              🎨 Pratonton Visual
            </span>
            <h1 className="font-display mt-2 text-2xl font-extrabold tracking-tight text-slate-900 sm:text-3xl">
              Ketaatan Malaikat
            </h1>
            <p className="mt-1 text-sm text-slate-500">
              Pendidikan Islam Tingkatan 2 · {totalImages} slot imej (4 kulit + 20 kad)
            </p>
          </div>
          <div className="flex flex-wrap items-center gap-2">
            <Link
              to="/"
              className="transition-soft rounded-full border border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
            >
              ← Portal
            </Link>
            <a
              href={assetUrl("images/courses/ketaatan-malaikat/README.md")}
              target="_blank"
              rel="noreferrer"
              className="transition-soft rounded-full bg-forest px-4 py-2 text-xs font-bold text-white shadow-md shadow-forest/20 hover:bg-forest-dark"
            >
              📋 Senarai Semak
            </a>
            <a
              href={assetUrl("ayat/ketaatan-malaikat/README.md")}
              target="_blank"
              rel="noreferrer"
              className="transition-soft rounded-full border border-forest/20 bg-white px-4 py-2 text-xs font-bold text-forest hover:border-forest/40 hover:bg-forest/5"
            >
              🕌 Ayat Siap
            </a>
          </div>
        </div>
      </header>

      <main className="mx-auto w-full max-w-6xl px-4 py-6 sm:px-6 sm:py-8">
        <div className="mb-6 rounded-2xl border border-sun/50 bg-sun-light/70 px-4 py-3 text-sm leading-6 text-slate-700">
          <strong className="font-bold text-sand-dark">Ruang kerja imej.</strong>{" "}
          Simpan imej 2:3 (1024 × 1536 px) dalam{" "}
          <code className="rounded bg-white/80 px-1.5 py-0.5 text-[11px] font-semibold text-slate-700">
            public/images/courses/ketaatan-malaikat/
          </code>{" "}
          mengikut nama fail di bawah. Selagi imej belum ada, kotak placeholder akan
          dipaparkan. Imej tidak dipotong pada PC, tablet atau telefon.
        </div>

        <section aria-label="Pilih modul" className="grid gap-3 sm:grid-cols-2 lg:grid-cols-4">
          {KETAATAN_MALAIKAT_MODULES.map((m, index) => {
            const active = index === moduleIndex;
            return (
              <button
                key={m.id}
                type="button"
                onClick={() => setModuleIndex(index)}
                aria-pressed={active}
                className={cn(
                  "transition-soft rounded-2xl border px-4 py-3 text-left",
                  active
                    ? "border-forest/30 bg-gradient-to-br from-forest to-forest-light text-white shadow-lg shadow-forest/20"
                    : "border-slate-200 bg-white text-slate-700 hover:border-forest/30 hover:bg-forest/5",
                )}
              >
                <span
                  className={cn(
                    "text-[10px] font-extrabold uppercase tracking-[0.18em]",
                    active ? "text-white/70" : "text-forest/60",
                  )}
                >
                  {m.num}
                </span>
                <span className="font-display mt-1 block text-sm font-extrabold leading-snug">
                  {m.title}
                </span>
                <span
                  className={cn(
                    "mt-1 block text-[11px] leading-4",
                    active ? "text-white/70" : "text-slate-400",
                  )}
                >
                  1 kulit · {m.cards.length} kad
                </span>
              </button>
            );
          })}
        </section>

        <div className="mt-6 grid gap-6 lg:grid-cols-[minmax(0,1fr)_380px] lg:items-start">
          <section aria-label="Pratonton kad" className="card-pop p-4 sm:p-6">
            <div className="mb-4 flex flex-wrap items-center justify-between gap-2">
              <div>
                <p className="text-[10px] font-extrabold uppercase tracking-[0.2em] text-forest/60">
                  {isCover ? "Kulit modul" : `Kad ${itemIndex} daripada ${module.cards.length}`}
                </p>
                <h2 className="font-display mt-1 text-lg font-extrabold text-slate-900">
                  {isCover ? module.title : item.title}
                </h2>
              </div>
              <span className="rounded-full bg-slate-100 px-3 py-1 text-[11px] font-bold text-slate-500">
                {currentNumber} / {totalImages}
              </span>
            </div>

            <VisualCard
              key={item.id}
              card={item}
              priority
              showPath
              className="max-w-[min(100%,32rem)]"
            />

            <div className="mt-4 flex items-center justify-between gap-2">
              <button
                type="button"
                onClick={() => setItemIndex((i) => Math.max(0, i - 1))}
                disabled={itemIndex === 0}
                className="transition-soft rounded-full border border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-600 hover:border-forest/30 hover:text-forest disabled:cursor-not-allowed disabled:opacity-40"
              >
                ← Sebelum
              </button>
              <p className="hidden text-center text-[11px] font-semibold text-slate-400 sm:block">
                Guna kekunci ← → untuk menavigasi
              </p>
              <button
                type="button"
                onClick={() => setItemIndex((i) => Math.min(items.length - 1, i + 1))}
                disabled={itemIndex === items.length - 1}
                className="transition-soft rounded-full border border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-600 hover:border-forest/30 hover:text-forest disabled:cursor-not-allowed disabled:opacity-40"
              >
                Seterusnya →
              </button>
            </div>

            <div className="mt-5 grid grid-cols-3 gap-2 sm:grid-cols-6">
              {items.map((it, index) => {
                const active = index === itemIndex;
                return (
                  <button
                    key={it.id}
                    type="button"
                    onClick={() => setItemIndex(index)}
                    aria-pressed={active}
                    title={index === 0 ? "Kulit modul" : it.title}
                    className={cn(
                      "transition-soft rounded-xl border px-2 py-2 text-center",
                      active
                        ? "border-forest/30 bg-forest text-white shadow-md shadow-forest/20"
                        : "border-slate-200 bg-white text-slate-500 hover:border-forest/30 hover:text-forest",
                    )}
                  >
                    <span className="block text-[10px] font-extrabold uppercase tracking-wide">
                      {index === 0 ? "Kulit" : `K${index}`}
                    </span>
                    <span className="mt-0.5 block truncate text-[10px] font-semibold">
                      {index === 0 ? "Modul" : it.title}
                    </span>
                  </button>
                );
              })}
            </div>
          </section>

          <aside className="space-y-4">
            <section className="card-pop p-5">
              <div className="flex flex-wrap items-center gap-2">
                <span className="rounded-full bg-forest/10 px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.16em] text-forest">
                  {isCover ? "Kulit" : item.kind === "QUOTE" ? "Dalil" : item.kind === "SUMMARY" ? "Rumusan" : "Nota"}
                </span>
                {item.source && (
                  <span className="text-[11px] font-semibold text-slate-500">{item.source}</span>
                )}
              </div>
              <h3 className="font-display mt-3 text-xl font-extrabold leading-tight text-slate-900">
                {isCover ? module.title : item.title}
              </h3>
              <p className="mt-2 text-sm leading-6 text-slate-600">{item.sentence}</p>

              {item.arabic && (
                <div className="mt-4 rounded-2xl border border-sun/50 bg-sun-light/60 px-4 py-3">
                  <p
                    className="arabic-text text-right text-xl leading-[2.4] text-slate-900"
                    lang="ar"
                    dir="rtl"
                  >
                    {item.arabic}
                  </p>
                  {item.translation && (
                    <p className="mt-3 border-t border-sun/30 pt-3 text-xs leading-5 text-slate-600">
                      {item.translation}
                    </p>
                  )}
                </div>
              )}

              {item.transcript && (
                <details className="mt-4 rounded-2xl bg-slate-50 px-4 py-3">
                  <summary className="cursor-pointer text-xs font-bold text-slate-600">
                    📝 Transkrip / teks penuh
                  </summary>
                  <p className="mt-2 text-xs leading-6 text-slate-500">{item.transcript}</p>
                </details>
              )}

              <div className="mt-5 space-y-2 border-t border-slate-100 pt-4">
                <p className="text-[10px] font-extrabold uppercase tracking-[0.18em] text-slate-400">
                  Fail imej
                </p>
                <div className="flex items-start gap-2">
                  <code className="min-w-0 flex-1 break-all rounded-xl bg-slate-50 px-3 py-2 text-[11px] font-semibold text-slate-600">
                    public/{item.image}
                  </code>
                  <CopyButton value={`public/${item.image}`} label="Salin" />
                </div>
                <div className="flex flex-wrap items-center gap-2 text-[11px] text-slate-400">
                  <span className="rounded-full bg-slate-100 px-2.5 py-1 font-semibold">
                    1024 × 1536 px
                  </span>
                  <span className="rounded-full bg-slate-100 px-2.5 py-1 font-semibold">
                    Nisbah 2:3
                  </span>
                  <a
                    href={assetUrl(item.image)}
                    target="_blank"
                    rel="noreferrer"
                    className="font-bold text-forest hover:underline"
                  >
                    Buka imej ↗
                  </a>
                </div>
              </div>
            </section>

            <section className="card-pop p-5">
              <h3 className="font-display text-sm font-extrabold text-slate-900">
                📋 Senarai fail modul ini
              </h3>
              <p className="mt-1 text-[11px] leading-5 text-slate-400">
                Klik “Salin” untuk menyalin laluan fail ke terminal atau alat imej anda.
              </p>
              <ul className="mt-3 space-y-1.5">
                {[coverAsCard(moduleIndex), ...module.cards].map((it) => (
                  <li
                    key={it.id}
                    className="flex items-center justify-between gap-2 rounded-xl border border-slate-100 bg-slate-50/70 px-3 py-2"
                  >
                    <code className="min-w-0 break-all text-[10px] font-semibold text-slate-600">
                      {it.image.split("/").pop()}
                    </code>
                    <CopyButton value={`public/${it.image}`} label="Salin" />
                  </li>
                ))}
              </ul>
            </section>
          </aside>
        </div>
      </main>
    </div>
  );
}
