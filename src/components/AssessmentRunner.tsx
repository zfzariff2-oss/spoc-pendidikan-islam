import { useEffect, useMemo, useState } from "react";
import { Link } from "react-router-dom";
import type { Question } from "@/content/publicTypes";
import type { FinalSubmitResult } from "@/lib/types";
import { supabase } from "@/lib/supabase";
import { cn, formatClock } from "@/lib/utils";
import { playClick, playError, playSuccess } from "@/lib/sfx";
import { playAudioOrSpeak, questionAudioUrl, stopAllAudio } from "@/lib/tts";
import {
  allAnswered,
  answeredCount,
  answeredSubQuestions,
  optionText,
  questionSubCount,
  questionType,
  totalSubQuestions,
  visibleOptions,
  type AnswerMap,
  type AnswerValue,
} from "@/lib/quizAnswer";
import { Alert, PrimaryButton } from "./ui";
import QuestionInput from "./QuestionInput";
import AnswerReview from "./AnswerReview";

export default function AssessmentRunner({
  questions,
  startedAt,
  onSubmitted,
}: {
  questions: Question[];
  startedAt: string;
  onSubmitted?: () => void;
}) {
  const [idx, setIdx] = useState(0);
  const [answers, setAnswers] = useState<AnswerMap>({});
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<FinalSubmitResult | null>(null);
  const [elapsed, setElapsed] = useState(() =>
    Math.max(0, Math.floor((Date.now() - new Date(startedAt).getTime()) / 1000)),
  );

  useEffect(() => {
    if (result) return;
    const timer = window.setInterval(() => {
      setElapsed(Math.max(0, Math.floor((Date.now() - new Date(startedAt).getTime()) / 1000)));
    }, 1000);
    return () => window.clearInterval(timer);
  }, [startedAt, result]);

  const q = questions[idx];
  const answered = answeredCount(questions, answers);
  const totalSub = totalSubQuestions(questions);
  const allComplete = allAnswered(questions, answers);
  const progressPct = totalSub === 0 ? 0 : Math.round((answered / totalSub) * 100);

  useEffect(() => {
    stopAllAudio();
  }, [idx]);

  useEffect(() => {
    if (result) stopAllAudio();
  }, [result]);

  useEffect(() => {
    return () => stopAllAudio();
  }, []);

  const questionById = useMemo(() => new Map(questions.map((qq) => [qq.id, qq])), [questions]);

  function pick(questionId: string, value: AnswerValue) {
    if (result) return;
    setAnswers((current) => ({ ...current, [questionId]: value }));
  }

  async function submit() {
    if (submitting || !allComplete) return;
    setSubmitting(true);
    setError(null);
    try {
      const payload: AnswerMap = {};
      for (const question of questions) {
        const answer = answers[question.id];
        if (answer !== undefined) payload[question.id] = answer;
      }
      const { data, error: rpcError } = await supabase.rpc("submit_final_assessment", {
        p_answers: payload,
      });
      if (rpcError) {
        playError();
        setError(rpcError.message);
        return;
      }
      setResult(data as FinalSubmitResult);
      playSuccess();
      onSubmitted?.();
      window.scrollTo({ top: 0, behavior: "smooth" });
    } catch (e) {
      playError();
      setError(e instanceof Error ? e.message : "Gagal menghantar pentaksiran.");
    } finally {
      setSubmitting(false);
    }
  }

  function readQuestion() {
    if (!q) return;
    playClick();
    const type = questionType(q);
    let text = q.question.replace(/\{\{blank\}\}/g, "kosong");
    if (type === "MCQ") {
      text += `. ${visibleOptions(q)
        .map((key) => `${key}. ${optionText(q, key)}`)
        .join(". ")}`;
    } else if (type === "TRUE_FALSE") {
      text += ". Pilih betul atau salah.";
    } else if (type === "FILL_BLANK") {
      text += `. Pilihan jawapan: ${(q.wordBank ?? []).join(", ")}.`;
    } else if (type === "MATCHING") {
      text += `. Ruang A: ${(q.leftItems ?? [])
        .map((item) => `${item.key}. ${item.text}`)
        .join(". ")}. Ruang B: ${(q.rightItems ?? [])
        .map((item) => `${item.key}. ${item.text}`)
        .join(". ")}.`;
    }
    playAudioOrSpeak(questionAudioUrl(q.id), text);
  }

  if (result) {
    const pending = result.grading_status === "PENDING";
    const certificate = result.certificate_number;

    return (
      <div className="animate-fade-up">
        <div
          className={cn(
            "card-pop overflow-hidden text-center",
            pending
              ? "bg-gradient-to-br from-sun-light via-white to-sky-light"
              : "bg-gradient-to-br from-mint-light via-white to-sky-light",
          )}
        >
          <div className="px-6 py-8">
            <span aria-hidden className="animate-floaty inline-block text-5xl">
              {pending ? "⏳" : "🎉"}
            </span>
            <p className="font-display mt-2 text-3xl font-extrabold text-slate-900">
              {pending ? "Pentaksiran dihantar" : "Pentaksiran selesai!"}
            </p>

            {pending ? (
              <>
                <p className="mx-auto mt-3 max-w-lg text-sm leading-6 text-slate-600">
                  Jawapan objektif telah dimarkah. Jawapan struktur/KBAT akan disemak
                  oleh guru. Sijil akan dikeluarkan selepas semakan selesai.
                </p>
                <p className="mt-4 text-xs font-bold uppercase tracking-widest text-slate-400">
                  Markah objektif sementara
                </p>
                <p className="font-display mt-1 text-6xl font-extrabold text-forest">
                  {result.score}
                  <span className="text-2xl text-slate-400"> / {result.total}</span>
                </p>
                <p className="font-display mt-1 text-xl font-extrabold text-slate-700">{result.percentage}%</p>
                {result.pending_count ? (
                  <p className="mt-2 inline-block rounded-full bg-sun-light px-4 py-1.5 text-xs font-bold text-sand-dark">
                    {result.pending_count} jawapan menunggu semakan guru
                  </p>
                ) : null}
                <p className="mt-3 text-xs font-medium text-slate-400">
                  ⏱ {formatClock(result.duration_seconds)}
                </p>
                <div className="mt-6 flex flex-wrap justify-center gap-3">
                  <Link
                    to="/dashboard"
                    onClick={playClick}
                    className="transition-soft rounded-full bg-forest px-6 py-2.5 text-sm font-bold text-white shadow-lg shadow-forest/25 hover:bg-forest-light"
                  >
                    Kembali ke dashboard
                  </Link>
                  <Link
                    to="/kemajuan"
                    onClick={playClick}
                    className="transition-soft rounded-full border-2 border-slate-200 bg-white px-5 py-2.5 text-sm font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
                  >
                    Lihat kemajuan
                  </Link>
                </div>
              </>
            ) : (
              <>
                <p className="mt-2 text-sm text-slate-600">
                  Tahniah kerana menyelesaikan kursus ini. Sijil anda telah dikeluarkan.
                </p>
                <p className="mt-4 text-xs font-bold uppercase tracking-widest text-slate-400">Markah Anda</p>
                <p className="font-display mt-1 text-6xl font-extrabold text-forest">
                  {result.score}
                  <span className="text-2xl text-slate-400"> / {result.total}</span>
                </p>
                <p className="font-display mt-1 text-xl font-extrabold text-slate-700">{result.percentage}%</p>
                <div className="mx-auto mt-4 flex max-w-md flex-wrap items-center justify-center gap-2 text-sm">
                  <span className="rounded-full bg-white px-4 py-1.5 font-bold text-slate-600 shadow-sm">
                    ⏱ {formatClock(result.duration_seconds)}
                  </span>
                  {result.rank ? (
                    <span className="rounded-full bg-sun-light px-4 py-1.5 font-bold text-sand-dark">
                      🏅 Kedudukan #{result.rank}
                    </span>
                  ) : null}
                  {certificate ? (
                    <span className="rounded-full bg-white px-4 py-1.5 font-mono text-xs font-bold text-slate-500 shadow-sm">
                      {certificate}
                    </span>
                  ) : null}
                </div>
                <div className="mt-6 flex flex-wrap justify-center gap-3">
                  <Link
                    to="/sijil"
                    onClick={playClick}
                    className="transition-soft rounded-full bg-gradient-to-r from-sun to-coral px-7 py-3 text-sm font-bold tracking-wide text-white shadow-lg shadow-coral/25 hover:-translate-y-0.5"
                  >
                    🏆 LIHAT SIJIL
                  </Link>
                  <Link
                    to="/ranking"
                    onClick={playClick}
                    className="transition-soft rounded-full border-2 border-forest/20 bg-white px-6 py-2.5 text-sm font-bold text-forest hover:bg-forest hover:text-white"
                  >
                    🏅 Lihat Ranking
                  </Link>
                </div>
                <p className="mt-4 text-xs text-slate-400">
                  Hanya satu percubaan dibenarkan — keputusan ini adalah muktamad.
                </p>
              </>
            )}
          </div>
        </div>

        <AnswerReview review={result.review} questions={questions} />
      </div>
    );
  }

  if (!q) return <Alert>Pentaksiran ini belum mempunyai soalan.</Alert>;

  return (
    <div>
      <div className="card-pop p-4 md:p-5">
        <div className="flex flex-wrap items-center justify-between gap-2 text-xs font-semibold text-slate-500">
          <span className="rounded-full bg-grape/10 px-3 py-1 text-grape">
            📝 Soalan {idx + 1} / {questions.length}
          </span>
          <span className="rounded-full bg-sun-light px-3 py-1 font-mono font-bold text-sand-dark" aria-live="polite">
            ⏱ {formatClock(elapsed)}
          </span>
        </div>
        <div className="mt-3 flex gap-1.5" aria-hidden>
          {questions.map((question, i) => {
            const sub = answeredSubQuestions(question, answers[question.id]);
            const done = sub >= questionSubCount(question);
            return (
              <button
                key={question.id}
                onClick={() => {
                  playClick();
                  setIdx(i);
                }}
                tabIndex={-1}
                className={cn(
                  "h-2.5 flex-1 rounded-full",
                  done
                    ? "bg-gradient-to-r from-grape to-sky"
                    : sub > 0
                      ? "bg-sun/60"
                      : i === idx
                        ? "bg-grape/40"
                        : "bg-slate-200",
                )}
              />
            );
          })}
        </div>
        <p className="mt-2 text-[11px] font-medium text-slate-400">
          Dijawab {answered}/{totalSub} item • {progressPct}% • Satu percubaan sahaja
        </p>
      </div>

      <div key={q.id} className="card-pop animate-pop-in mt-5 p-6 md:p-8">
        <div className="flex flex-wrap items-start justify-between gap-3">
          <p className="font-display text-xl font-extrabold leading-relaxed text-slate-900 md:text-2xl">
            {q.question.replace(/\{\{blank\}\}/g, "__________")}
          </p>
          <button
            onClick={readQuestion}
            className="transition-soft shrink-0 rounded-full bg-forest/10 px-3 py-1.5 text-[11px] font-bold text-forest hover:bg-forest hover:text-white"
          >
            🔊 Baca Soalan
          </button>
        </div>

        <QuestionInput
          question={q}
          value={answers[q.id]}
          onChange={(value) => pick(q.id, value)}
        />
      </div>

      {error && (
        <div className="mt-4">
          <Alert>{error}</Alert>
        </div>
      )}

      <div className="mt-6 flex items-center justify-between gap-3">
        <button
          onClick={() => {
            playClick();
            setIdx((i) => Math.max(0, i - 1));
          }}
          disabled={idx === 0}
          className="transition-soft rounded-full border-2 border-slate-200 bg-white px-5 py-2.5 text-sm font-bold text-slate-600 hover:border-forest/30 hover:text-forest disabled:opacity-30"
        >
          ← Sebelum
        </button>
        {idx < questions.length - 1 ? (
          <PrimaryButton onClick={() => setIdx((i) => i + 1)}>SETERUSNYA →</PrimaryButton>
        ) : (
          <PrimaryButton
            onClick={submit}
            disabled={!allComplete || submitting}
            title={allComplete ? "Hantar jawapan" : "Jawab semua soalan dahulu"}
          >
            {submitting ? "Menghantar…" : "HANTAR PENTAKSIRAN 🚀"}
          </PrimaryButton>
        )}
      </div>
      {!allComplete && (
        <p className="mt-3 text-right text-xs font-medium text-slate-400">
          Selesaikan semua {totalSub} item untuk menghantar.
        </p>
      )}
    </div>
  );
}
