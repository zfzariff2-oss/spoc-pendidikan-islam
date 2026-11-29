import { useCallback, useEffect, useMemo, useState } from "react";
import { useAuth } from "@/context/AuthContext";
import { supabase } from "@/lib/supabase";
import { formatDateTimeMY } from "@/lib/utils";
import { playClick, playError, playSuccess } from "@/lib/sfx";
import type {
  GradingAttemptDetail,
  GradingQuestion,
  PendingGradingData,
  PendingGradingItem,
} from "@/lib/types";
import AdminShell from "@/components/AdminShell";
import { Alert, EmptyState, Loading, PageHeader } from "@/components/ui";

type Draft = { points: string; feedback: string };

function itemKey(item: PendingGradingItem) {
  return `${item.attempt_type}-${item.attempt_id}`;
}

export default function AdminGradingPage() {
  const { profile } = useAuth();
  const [data, setData] = useState<PendingGradingData | null>(null);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [selected, setSelected] = useState<PendingGradingItem | null>(null);
  const [detail, setDetail] = useState<GradingAttemptDetail | null>(null);
  const [detailLoading, setDetailLoading] = useState(false);
  const [detailError, setDetailError] = useState<string | null>(null);
  const [drafts, setDrafts] = useState<Record<string, Draft>>({});
  const [savingId, setSavingId] = useState<string | null>(null);
  const [notice, setNotice] = useState<string | null>(null);

  const loadPending = useCallback(async () => {
    setLoading(true);
    setError(null);
    const { data: result, error: rpcError } = await supabase.rpc("staff_pending_grading");
    if (rpcError) setError(rpcError.message);
    else setData((result as PendingGradingData) ?? { module_attempts: [], final_attempts: [] });
    setLoading(false);
  }, []);

  useEffect(() => {
    void loadPending();
  }, [loadPending]);

  const loadDetail = useCallback(async (item: PendingGradingItem) => {
    setDetailLoading(true);
    setDetailError(null);
    const { data: result, error: rpcError } = await supabase.rpc("staff_attempt_detail", {
      p_attempt_type: item.attempt_type,
      p_attempt_id: item.attempt_id,
    });
    if (rpcError) {
      setDetailError(rpcError.message);
      setDetail(null);
    } else {
      const next = result as GradingAttemptDetail;
      setDetail(next);
      const nextDrafts: Record<string, Draft> = {};
      for (const question of next.questions ?? []) {
        nextDrafts[question.question_id] = {
          points: question.awarded_points == null ? "" : String(question.awarded_points),
          feedback: question.feedback ?? "",
        };
      }
      setDrafts(nextDrafts);
    }
    setDetailLoading(false);
  }, []);

  function selectItem(item: PendingGradingItem) {
    playClick();
    setSelected(item);
    setNotice(null);
    void loadDetail(item);
  }

  const pending = useMemo(() => {
    if (!data) return [] as PendingGradingItem[];
    return [...data.module_attempts, ...data.final_attempts].sort(
      (a, b) => new Date(b.submitted_at).getTime() - new Date(a.submitted_at).getTime(),
    );
  }, [data]);

  const totalPendingAnswers = pending.reduce((sum, item) => sum + item.pending_count, 0);

  async function saveGrade(question: GradingQuestion) {
    if (!detail || savingId) return;
    const draft = drafts[question.question_id];
    const points = Number.parseInt(draft?.points ?? "", 10);
    if (!Number.isFinite(points) || points < 0 || points > question.max_points) {
      playError();
      setNotice(`Markah untuk soalan ini mesti antara 0 dan ${question.max_points}.`);
      return;
    }

    setSavingId(question.question_id);
    setNotice(null);
    const { data: result, error: rpcError } = await supabase.rpc("staff_grade_question", {
      p_attempt_type: detail.attempt_type,
      p_attempt_id: detail.attempt_id,
      p_question_id: question.question_id,
      p_awarded_points: points,
      p_feedback: draft?.feedback ?? "",
    });

    if (rpcError) {
      playError();
      setNotice(rpcError.message);
      setSavingId(null);
      return;
    }

    playSuccess();
    const pendingCount = Number((result as { pending_count?: number } | null)?.pending_count ?? 0);
    setNotice(
      pendingCount > 0
        ? `Markah disimpan. Masih ada ${pendingCount} jawapan menunggu semakan.`
        : "Markah disimpan. Semua jawapan untuk percubaan ini telah disemak.",
    );
    await loadDetail(detail);
    await loadPending();
    setSavingId(null);
  }

  return (
    <AdminShell>
      <PageHeader
        kicker="SEMAKAN GURU"
        title="Semakan Jawapan Subjektif"
        desc={`Semak jawapan struktur/KBAT pelajar. Markah akan dikemas kini dan sijil/modul dibuka secara automatik. ${
          totalPendingAnswers > 0 ? `${totalPendingAnswers} jawapan menunggu semakan.` : ""
        }`}
      />

      {notice && (
        <div className="mt-4">
          <Alert kind="info">{notice}</Alert>
        </div>
      )}

      {loading ? (
        <Loading text="Memuatkan senarai semakan…" />
      ) : error ? (
        <div className="mt-6">
          <Alert>{error}</Alert>
        </div>
      ) : pending.length === 0 ? (
        <div className="mt-6">
          <EmptyState
            icon="✅"
            title="Tiada jawapan menunggu semakan"
            desc="Semua jawapan subjektif telah disemak. Terima kasih!"
          />
        </div>
      ) : (
        <div className="mt-6 grid gap-5 lg:grid-cols-[minmax(0,0.85fr)_minmax(0,1.15fr)] lg:items-start">
          <section className="space-y-3" aria-label="Senarai percubaan">
            {pending.map((item) => {
              const active = selected && itemKey(selected) === itemKey(item);
              return (
                <button
                  key={itemKey(item)}
                  type="button"
                  onClick={() => selectItem(item)}
                  className={`w-full rounded-2xl border-2 p-4 text-left transition-soft ${
                    active
                      ? "border-forest/40 bg-forest/5 shadow-md"
                      : "border-slate-200 bg-white hover:border-forest/30 hover:bg-forest/5"
                  }`}
                >
                  <div className="flex flex-wrap items-center justify-between gap-2">
                    <span className="rounded-full bg-sun-light px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.14em] text-sand-dark">
                      {item.attempt_type === "QUIZ" ? "Kuiz Modul" : "Pentaksiran Akhir"}
                    </span>
                    <span className="text-[11px] font-semibold text-slate-400">
                      {formatDateTimeMY(item.submitted_at)}
                    </span>
                  </div>
                  <p className="font-display mt-2 text-lg font-extrabold text-slate-900">
                    {item.student_name ?? "Pelajar"}
                  </p>
                  <p className="text-xs font-medium text-slate-500">
                    {item.class_name ?? "—"} • {item.course_title}
                  </p>
                  <p className="mt-1 truncate text-xs font-semibold text-slate-600">{item.quiz_title}</p>
                  <div className="mt-2 flex flex-wrap items-center gap-2 text-[11px] font-bold">
                    <span className="rounded-full bg-coral-light px-3 py-1 text-coral-dark">
                      {item.pending_count} menunggu
                    </span>
                    <span className="rounded-full bg-slate-100 px-3 py-1 text-slate-500">
                      {item.score}/{item.total} markah
                    </span>
                  </div>
                </button>
              );
            })}
          </section>

          <section className="card-pop p-5" aria-label="Butiran semakan">
            {!selected ? (
              <div className="py-10 text-center">
                <span aria-hidden className="text-5xl">👈</span>
                <p className="font-display mt-3 text-xl font-extrabold text-slate-800">
                  Pilih satu percubaan
                </p>
                <p className="mt-1 text-sm text-slate-500">
                  Jawapan pelajar dan rubrik pemarkahan akan dipaparkan di sini.
                </p>
              </div>
            ) : detailLoading ? (
              <Loading text="Memuatkan jawapan…" />
            ) : detailError || !detail ? (
              <Alert>{detailError ?? "Butiran tidak dapat dimuatkan."}</Alert>
            ) : (
              <div>
                <div className="border-b border-slate-100 pb-4">
                  <p className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-forest/60">
                    {detail.attempt_type === "QUIZ" ? "Kuiz Modul" : "Pentaksiran Akhir"}
                  </p>
                  <h2 className="font-display mt-1 text-xl font-extrabold text-slate-900">
                    {detail.student_name ?? "Pelajar"}
                  </h2>
                  <p className="text-xs font-medium text-slate-500">
                    {detail.class_name ?? "—"} • {detail.course_title}
                  </p>
                  <p className="mt-1 text-xs font-semibold text-slate-600">{detail.quiz_title}</p>
                  <p className="mt-2 text-xs text-slate-400">
                    Dihantar {formatDateTimeMY(detail.submitted_at)} • Markah semasa{" "}
                    {detail.score}/{detail.total} ({detail.percentage}%)
                  </p>
                </div>

                <div className="mt-4 space-y-5">
                  {detail.questions.map((question, index) => {
                    const draft = drafts[question.question_id] ?? {
                      points: question.awarded_points == null ? "" : String(question.awarded_points),
                      feedback: question.feedback ?? "",
                    };
                    const graded = question.graded;
                    return (
                      <article key={question.question_id} className="rounded-2xl border border-slate-200 p-4">
                        <div className="flex flex-wrap items-start justify-between gap-2">
                          <p className="font-display text-sm font-extrabold text-slate-900">
                            Soalan {index + 1}
                          </p>
                          <span
                            className={`rounded-full px-3 py-1 text-[10px] font-extrabold ${
                              graded ? "bg-mint-light text-mint-dark" : "bg-sun-light text-sand-dark"
                            }`}
                          >
                            {graded ? "✓ Disemak" : "⏳ Menunggu"}
                          </span>
                        </div>
                        <p className="mt-2 text-sm leading-6 text-slate-700">{question.question}</p>

                        <div className="mt-3 rounded-xl bg-slate-50 px-4 py-3">
                          <p className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-slate-400">
                            Jawapan pelajar
                          </p>
                          <p className="mt-1 whitespace-pre-wrap text-sm leading-6 text-slate-700">
                            {question.answer || "—"}
                          </p>
                        </div>

                        {question.rubric && question.rubric.length > 0 && (
                          <div className="mt-3 rounded-xl border border-sun/40 bg-sun-light/50 px-4 py-3">
                            <p className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-sand-dark">
                              Rubrik
                            </p>
                            <ul className="mt-1 list-disc space-y-0.5 pl-5 text-xs leading-5 text-slate-600">
                              {question.rubric.map((line, lineIndex) => (
                                <li key={lineIndex}>{line}</li>
                              ))}
                            </ul>
                          </div>
                        )}

                        {question.model_answer && (
                          <details className="mt-3 rounded-xl bg-slate-50 px-4 py-3">
                            <summary className="cursor-pointer text-xs font-bold text-slate-500">
                              Contoh jawapan (untuk guru)
                            </summary>
                            <p className="mt-2 text-xs leading-5 text-slate-500">
                              {question.model_answer}
                            </p>
                          </details>
                        )}

                        <div className="mt-3 grid gap-3 sm:grid-cols-[7rem_1fr]">
                          <label className="block">
                            <span className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-slate-400">
                              Markah / {question.max_points}
                            </span>
                            <input
                              type="number"
                              min={0}
                              max={question.max_points}
                              value={draft.points}
                              onChange={(event) =>
                                setDrafts((current) => ({
                                  ...current,
                                  [question.question_id]: {
                                    ...draft,
                                    points: event.target.value,
                                  },
                                }))
                              }
                              className="mt-1 w-full rounded-xl border-2 border-slate-200 px-3 py-2 text-sm font-bold text-slate-800 outline-none focus:border-forest/50"
                            />
                          </label>
                          <label className="block">
                            <span className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-slate-400">
                              Ulasan (pilihan)
                            </span>
                            <textarea
                              rows={2}
                              value={draft.feedback}
                              onChange={(event) =>
                                setDrafts((current) => ({
                                  ...current,
                                  [question.question_id]: {
                                    ...draft,
                                    feedback: event.target.value,
                                  },
                                }))
                              }
                              placeholder="Contoh: Huraian baik, tambah dalil."
                              className="mt-1 w-full resize-y rounded-xl border-2 border-slate-200 px-3 py-2 text-sm text-slate-700 outline-none placeholder:text-slate-300 focus:border-forest/50"
                            />
                          </label>
                        </div>

                        <button
                          type="button"
                          onClick={() => void saveGrade(question)}
                          disabled={savingId === question.question_id}
                          className="transition-soft mt-3 rounded-full bg-forest px-5 py-2 text-xs font-bold text-white shadow-md shadow-forest/20 hover:bg-forest-light disabled:cursor-wait disabled:opacity-60"
                        >
                          {savingId === question.question_id
                            ? "Menyimpan…"
                            : graded
                              ? "Kemas kini markah"
                              : "Simpan markah"}
                        </button>
                      </article>
                    );
                  })}
                </div>

                {detail.questions.every((question) => question.graded) && (
                  <div className="mt-4 rounded-2xl bg-mint-light/60 px-4 py-3 text-sm font-semibold text-mint-dark">
                    ✅ Semua jawapan untuk percubaan ini telah disemak. Markah, status modul dan sijil
                    telah dikemas kini.
                  </div>
                )}
              </div>
            )}
          </section>
        </div>
      )}

      <p className="mt-6 text-center text-[11px] font-medium text-slate-400">
        Skop semakan mengikut kelas yang ditetapkan oleh pentadbir. {profile?.role === "TEACHER" ? "Anda hanya melihat kelas anda." : "Anda melihat semua kelas."}
      </p>
    </AdminShell>
  );
}
