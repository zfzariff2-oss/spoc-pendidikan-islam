import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import { useAuth } from "@/context/AuthContext";
import { useDashboard } from "@/hooks/useDashboard";
import { courseForClass, getCourseById } from "@/content/publicCourses";
import type { QuestionType } from "@/content/publicTypes";
import { supabase } from "@/lib/supabase";
import { formatDuration } from "@/lib/utils";
import { playError } from "@/lib/sfx";
import type { ReviewItem } from "@/lib/types";
import { questionSubCount, questionType, totalSubQuestions } from "@/lib/quizAnswer";
import SiteShell, { STUDENT_NAV } from "@/components/SiteShell";
import AssessmentRunner from "@/components/AssessmentRunner";
import AnswerReview from "@/components/AnswerReview";
import { Alert, Loading, PageHeader, PrimaryButton, ProgressBar } from "@/components/ui";

const TYPE_LABELS: Record<QuestionType, { title: string; desc: string }> = {
  MCQ: { title: "Objektif A–D", desc: "Pilih satu jawapan yang tepat." },
  TRUE_FALSE: { title: "Betul / Salah", desc: "Tentukan sama ada pernyataan betul atau salah." },
  MATCHING: { title: "Padanan", desc: "Padankan pernyataan dengan jawapan yang tepat." },
  FILL_BLANK: { title: "Isi Tempat Kosong", desc: "Pilih perkataan yang sesuai untuk melengkapkan ayat." },
  SUBJECTIVE: { title: "Struktur / KBAT", desc: "Jawab dengan lengkap; akan disemak oleh guru." },
};

export default function AssessmentPage() {
  const { profile } = useAuth();
  const { data, loading, error, reload } = useDashboard();
  const [starting, setStarting] = useState(false);
  const [startError, setStartError] = useState<string | null>(null);
  const [review, setReview] = useState<ReviewItem[] | null>(null);

  const final = data?.final;
  const submitted = final?.status === "SUBMITTED";
  const pending = final?.status === "PENDING_GRADING";

  const finalQuiz = useMemo(() => {
    const fallback = courseForClass(profile?.class_name).finalQuiz;
    if (!data?.course?.id) return fallback;
    return getCourseById(data.course.id)?.finalQuiz ?? fallback;
  }, [data?.course?.id, profile?.class_name]);

  const totalItems = totalSubQuestions(finalQuiz.questions);

  const breakdown = useMemo(() => {
    const counts: Record<QuestionType, number> = {
      MCQ: 0,
      TRUE_FALSE: 0,
      MATCHING: 0,
      FILL_BLANK: 0,
      SUBJECTIVE: 0,
    };
    for (const question of finalQuiz.questions) {
      counts[questionType(question)] += questionSubCount(question);
    }
    return (Object.keys(counts) as QuestionType[])
      .filter((type) => counts[type] > 0)
      .map((type) => ({
        type,
        count: counts[type],
        ...TYPE_LABELS[type],
      }));
  }, [finalQuiz.questions]);

  const hasSubjective = breakdown.some((item) => item.type === "SUBJECTIVE");

  useEffect(() => {
    if (!submitted && !pending) return;
    let cancelled = false;
    supabase
      .rpc("get_final_review")
      .then(({ data: result, error: rpcError }) => {
        if (cancelled) return;
        if (!rpcError) setReview((result as ReviewItem[]) ?? []);
      });
    return () => {
      cancelled = true;
    };
  }, [submitted, pending]);

  async function start() {
    setStarting(true);
    setStartError(null);
    try {
      const { error: rpcError } = await supabase.rpc("start_final_assessment");
      if (rpcError) {
        playError();
        setStartError(rpcError.message);
        return;
      }
      await reload();
    } catch (e) {
      playError();
      setStartError(e instanceof Error ? e.message : "Gagal memulakan pentaksiran.");
    } finally {
      setStarting(false);
    }
  }

  const shell = (children: React.ReactNode) => (
    <SiteShell
      kicker="PENTAKSIRAN"
      name={data?.profile.full_name ?? profile?.full_name ?? "Pelajar"}
      code={data?.profile.class_name ?? profile?.class_name ?? "—"}
      nav={STUDENT_NAV}
    >
      {children}
    </SiteShell>
  );

  if (loading) {
    return shell(<Loading text="Menyemak status pentaksiran…" />);
  }

  if (error || !data) {
    return shell(<Alert>{error ?? "Status pentaksiran tidak dapat dimuatkan."}</Alert>);
  }

  if (!final) {
    return shell(<Alert>Status pentaksiran tidak dijumpai.</Alert>);
  }

  if (final.status === "LOCKED") {
    return shell(
      <>
        <PageHeader
          kicker="PENTAKSIRAN AKHIR"
          title="Pentaksiran Akhir"
          desc={`${totalItems} item • Satu percubaan • Selesaikan semua modul dahulu.`}
        />
        <div className="mt-6 grid gap-5">
          <div className="card-pop animate-fade-up overflow-hidden bg-gradient-to-br from-sun-light via-white to-coral-light p-6">
            <div className="flex flex-wrap items-center justify-between gap-3">
              <div>
                <p className="text-sm font-bold text-slate-700">
                  Selesaikan semua modul dahulu — kemajuan {data.course_percentage}%
                </p>
                <p className="mt-1 text-xs font-medium text-slate-500">
                  {data.completed_lessons}/{data.total_lessons} modul selesai • Pentaksiran dibuka secara automatik.
                </p>
              </div>
              <span aria-hidden className="text-4xl">🔒</span>
            </div>
            <ProgressBar value={data.course_percentage} className="mt-4" />
            <div className="mt-5">
              <Link
                to="/pelajaran"
                className="transition-soft inline-flex items-center rounded-full bg-forest px-5 py-2.5 text-sm font-bold text-white shadow-lg shadow-forest/25 hover:bg-forest-light"
              >
                Teruskan belajar →
              </Link>
            </div>
          </div>
          <Alert kind="info">
            Setiap modul perlu diselesaikan (semua slaid + lulus kuiz modul) sebelum pentaksiran akhir dibuka.
            Kuiz subjektif akan disemak guru terlebih dahulu.
          </Alert>
        </div>
      </>
    );
  }

  if (final.status === "IN_PROGRESS" && final.started_at) {
    return shell(
      <>
        <PageHeader
          kicker="PENTAKSIRAN AKHIR"
          title="Pentaksiran Akhir"
          desc={`${totalItems} item • Satu percubaan • Masa sedang berjalan.`}
        />
        <div className="mt-6">
          <AssessmentRunner
            questions={finalQuiz.questions}
            startedAt={final.started_at}
            onSubmitted={() => void reload()}
          />
        </div>
      </>
    );
  }

  if (pending || submitted) {
    const isPending = pending;
    return shell(
      <>
        <PageHeader
          kicker="PENTAKSIRAN AKHIR"
          title={isPending ? "Pentaksiran Dihantar" : "Keputusan Pentaksiran"}
          desc={
            isPending
              ? "Jawapan struktur/KBAT sedang menunggu semakan guru."
              : "Keputusan muktamad — hanya satu percubaan dibenarkan."
          }
        />
        <div className="mt-6 grid gap-5">
          <div
            className={`card-pop animate-fade-up overflow-hidden p-6 text-center ${
              isPending
                ? "bg-gradient-to-br from-sun-light via-white to-sky-light"
                : "bg-gradient-to-br from-mint-light via-white to-sky-light"
            }`}
          >
            <span aria-hidden className="animate-floaty inline-block text-5xl">
              {isPending ? "⏳" : "🎉"}
            </span>
            <h2 className="font-display mt-2 text-3xl font-extrabold text-slate-900">
              {isPending ? "Menunggu semakan guru" : "Tahniah — pentaksiran selesai!"}
            </h2>
            <p className="mx-auto mt-2 max-w-lg text-sm leading-6 text-slate-600">
              {isPending
                ? "Markah objektif telah dikira. Sijil akan dikeluarkan selepas guru menyemak jawapan struktur/KBAT anda."
                : "Sijil anda telah dikeluarkan. Kursus lain yang tersedia boleh dipilih di dashboard bila-bila masa."}
            </p>
            <p className="mt-4 text-xs font-bold uppercase tracking-widest text-slate-400">Markah Anda</p>
            <p className="font-display mt-1 text-6xl font-extrabold text-forest">
              {final.score ?? 0}
              <span className="text-2xl text-slate-400"> / {final.total ?? 0}</span>
            </p>
            <p className="font-display mt-1 text-xl font-extrabold text-slate-700">{final.percentage ?? 0}%</p>
            <div className="mx-auto mt-4 flex max-w-md flex-wrap items-center justify-center gap-2 text-sm">
              <span className="rounded-full bg-white px-4 py-1.5 font-bold text-slate-600 shadow-sm">
                ⏱ {formatDuration(final.duration_seconds)}
              </span>
              {isPending ? (
                <span className="rounded-full bg-sun-light px-4 py-1.5 font-bold text-sand-dark">
                  {final.pending_count ?? 0} jawapan menunggu semakan
                </span>
              ) : (
                <>
                  <span className="rounded-full bg-sun-light px-4 py-1.5 font-bold text-sand-dark">
                    🏅 Kedudukan #{final.rank ?? "—"}
                  </span>
                  {final.certificate_number && (
                    <span className="rounded-full bg-white px-4 py-1.5 font-mono text-xs font-bold text-slate-500 shadow-sm">
                      {final.certificate_number}
                    </span>
                  )}
                </>
              )}
            </div>
            <div className="mt-6 flex flex-wrap justify-center gap-3">
              {!isPending && (
                <Link
                  to="/sijil"
                  className="transition-soft rounded-full bg-gradient-to-r from-sun to-coral px-7 py-3 text-sm font-bold tracking-wide text-white shadow-lg shadow-coral/25 hover:-translate-y-0.5"
                >
                  🏆 LIHAT SIJIL
                </Link>
              )}
              <Link
                to="/dashboard"
                className="transition-soft rounded-full border-2 border-forest/20 bg-white px-6 py-2.5 text-sm font-bold text-forest hover:bg-forest hover:text-white"
              >
                🏠 Dashboard — Pilih Kursus
              </Link>
              {!isPending && (
                <Link
                  to="/ranking"
                  className="transition-soft rounded-full border-2 border-forest/20 bg-white px-6 py-2.5 text-sm font-bold text-forest hover:bg-forest hover:text-white"
                >
                  🏅 Lihat Ranking
                </Link>
              )}
            </div>
          </div>

          {review && review.length > 0 && (
            <AnswerReview review={review} questions={finalQuiz.questions} />
          )}
        </div>
      </>
    );
  }

  // READY
  return shell(
    <>
      <PageHeader
        kicker="PENTAKSIRAN AKHIR"
        title="Pentaksiran Akhir"
        desc={`${totalItems} item merangkumi keseluruhan kursus. Satu percubaan sahaja.`}
      />
      <div className="mt-6 grid gap-5">
        <div className="card-pop animate-fade-up overflow-hidden bg-gradient-to-r from-grape/10 via-white to-sky/10 p-6">
          <div className="flex flex-wrap items-center justify-between gap-3">
            <div>
              <span className="inline-flex items-center rounded-full bg-grape/10 px-3 py-1 text-[11px] font-bold tracking-widest text-grape">
                📝 {totalItems} ITEM
              </span>
              <h2 className="font-display mt-2 text-2xl font-extrabold text-slate-900">Sedia untuk pentaksiran akhir?</h2>
              <p className="mt-1 max-w-2xl text-sm leading-6 text-slate-500">
                Anda hanya boleh menjawab <b>sekali sahaja</b>. Masa bermula sebaik sahaja anda menekan butang di bawah.
                {hasSubjective
                  ? " Sijil akan dikeluarkan selepas guru menyemak jawapan struktur/KBAT."
                  : " Sijil akan diberikan selepas anda menghantar, tanpa mengira markah."}
              </p>
            </div>
            <span aria-hidden className="animate-floaty hidden text-5xl md:block">🎯</span>
          </div>
        </div>

        <div className="grid gap-4 sm:grid-cols-2 lg:grid-cols-3">
          {breakdown.map((item) => (
            <div key={item.type} className="card-pop p-5">
              <p className="text-xs font-bold tracking-widest text-slate-400">{item.count} ITEM</p>
              <p className="font-display mt-1 text-lg font-extrabold text-slate-800">{item.title}</p>
              <p className="mt-1 text-xs text-slate-500">{item.desc}</p>
            </div>
          ))}
        </div>

        <Alert kind="info">
          {hasSubjective
            ? "Ranking akan dikemas kini selepas semakan guru selesai. Anda boleh melihat kedudukan sendiri selepas itu."
            : "Ranking disusun mengikut markah tertinggi, kemudian masa paling singkat. Anda boleh melihat top 20 dan kedudukan sendiri selepas menghantar."}
        </Alert>

        {startError && <Alert>{startError}</Alert>}

        <div className="flex flex-wrap items-center gap-3">
          <PrimaryButton onClick={start} disabled={starting}>
            {starting ? "Memulakan…" : "MULA PENTAKSIRAN →"}
          </PrimaryButton>
          <Link to="/pelajaran" className="text-sm font-bold text-forest underline">
            Ulang kaji modul dahulu
          </Link>
        </div>
      </div>
    </>
  );
}
