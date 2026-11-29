import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import type { Question } from "@/content/publicTypes";
import type { QuizSubmitResult } from "@/lib/types";
import { supabase } from "@/lib/supabase";
import { cn } from "@/lib/utils";
import { playClick, playError, playSuccess, playWrong } from "@/lib/sfx";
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

export default function QuizRunner({
  quizId,
  title,
  passingScore,
  questions,
  nextHref = "/dashboard",
  onSubmitted,
}: {
  quizId: string;
  title: string;
  passingScore: number;
  questions: Question[];
  nextHref?: string;
  onSubmitted?: () => void;
}) {
  const [idx, setIdx] = useState(0);
  const [answers, setAnswers] = useState<AnswerMap>({});
  const [submitting, setSubmitting] = useState(false);
  const [error, setError] = useState<string | null>(null);
  const [result, setResult] = useState<QuizSubmitResult | null>(null);

  const q = questions[idx];
  const answered = answeredCount(questions, answers);
  const totalSub = totalSubQuestions(questions);
  const allComplete = allAnswered(questions, answers);

  useEffect(() => {
    stopAllAudio();
  }, [idx]);

  useEffect(() => {
    if (result) stopAllAudio();
  }, [result]);

  useEffect(() => {
    return () => stopAllAudio();
  }, []);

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
      const { data, error: rpcError } = await supabase.rpc("submit_quiz", {
        p_quiz_id: quizId,
        p_answers: payload,
      });
      if (rpcError) {
        playError();
        setError(rpcError.message);
        return;
      }
      const submitted = data as QuizSubmitResult;
      setResult(submitted);
      if (submitted.grading_status === "PENDING") {
        playSuccess();
      } else if (submitted.passed) {
        playSuccess();
      } else {
        playWrong();
      }
      onSubmitted?.();
      window.scrollTo({ top: 0, behavior: "smooth" });
    } catch (e) {
      playError();
      setError(e instanceof Error ? e.message : "Gagal menghantar kuiz.");
    } finally {
      setSubmitting(false);
    }
  }

  function retry() {
    playClick();
    setResult(null);
    setAnswers({});
    setIdx(0);
    setError(null);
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
    const passed = !!result.passed;

    return (
      <div className="animate-fade-up">
        <div
          className={cn(
            "card-pop overflow-hidden text-center",
            pending
              ? "bg-gradient-to-br from-sun-light via-white to-sky-light"
              : passed
                ? "bg-gradient-to-br from-mint-light via-white to-sky-light"
                : "bg-gradient-to-br from-sun-light via-white to-coral-light",
          )}
        >
          <div className="px-6 py-8">
            <span aria-hidden className="animate-floaty inline-block text-5xl">
              {pending ? "⏳" : passed ? "🎉" : "💪"}
            </span>
            <p className="font-display mt-2 text-3xl font-extrabold text-slate-900">
              {pending ? "Jawapan dihantar" : passed ? "Syabas, lulus!" : "Belum lulus — jangan putus asa!"}
            </p>

            {pending ? (
              <>
                <p className="mx-auto mt-3 max-w-lg text-sm leading-6 text-slate-600">
                  Guru akan menyemak jawapan subjektif anda. Markah penuh dan status
                  lulus akan dikemas kini selepas semakan selesai.
                </p>
                <p className="mt-4 text-xs font-bold uppercase tracking-widest text-slate-400">
                  Markah objektif sementara
                </p>
                <p className="font-display mt-1 text-5xl font-extrabold text-forest">
                  {result.score}
                  <span className="text-2xl text-slate-400"> / {result.total}</span>
                </p>
                {result.pending_count ? (
                  <p className="mt-2 inline-block rounded-full bg-sun-light px-4 py-1.5 text-xs font-bold text-sand-dark">
                    {result.pending_count} jawapan menunggu semakan guru
                  </p>
                ) : null}
                <div className="mt-6 flex flex-wrap justify-center gap-3">
                  <Link
                    to="/dashboard"
                    onClick={playClick}
                    className="transition-soft rounded-full bg-forest px-6 py-2.5 text-sm font-bold text-white shadow-lg shadow-forest/25 hover:bg-forest-light"
                  >
                    Kembali ke dashboard
                  </Link>
                  <Link
                    to="/pelajaran"
                    onClick={playClick}
                    className="transition-soft rounded-full border-2 border-slate-200 bg-white px-5 py-2.5 text-sm font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
                  >
                    Lihat modul
                  </Link>
                </div>
              </>
            ) : (
              <>
                <p className="mt-4 text-xs font-bold uppercase tracking-widest text-slate-400">Markah Anda</p>
                <p className="font-display mt-1 text-6xl font-extrabold text-forest">
                  {result.score}
                  <span className="text-2xl text-slate-400"> / {result.total}</span>
                </p>
                <p className="font-display mt-1 text-xl font-extrabold text-slate-700">{result.percentage}%</p>
                <p
                  className={cn(
                    "mx-auto mt-3 inline-block rounded-full px-4 py-1.5 text-sm font-bold",
                    passed ? "bg-mint-light text-mint-dark" : "bg-coral-light text-coral-dark",
                  )}
                >
                  {passed ? "✓ LULUS" : `Markah minimum: ${result.passing_score}%`}
                </p>
                {!passed && (
                  <p className="mx-auto mt-3 max-w-md text-sm text-slate-500">
                    Ulang kaji slaid modul, kemudian cuba kuiz ini sekali lagi. Percubaan tanpa had.
                    Modul seterusnya hanya dibuka selepas anda lulus.
                  </p>
                )}
                {passed && (
                  <div className="mt-5 flex flex-wrap justify-center gap-3">
                    <Link
                      to={nextHref}
                      onClick={playClick}
                      className="transition-soft rounded-full bg-forest px-6 py-2.5 text-sm font-bold text-white shadow-lg shadow-forest/25 hover:bg-forest-light"
                    >
                      Teruskan belajar →
                    </Link>
                    <button
                      onClick={retry}
                      className="transition-soft rounded-full border-2 border-slate-200 bg-white px-5 py-2.5 text-sm font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
                    >
                      Cuba lagi untuk markah lebih tinggi
                    </button>
                  </div>
                )}
                {!passed && (
                  <button
                    onClick={retry}
                    className="transition-soft mt-5 block w-full rounded-full bg-forest px-6 py-3 text-sm font-bold tracking-wide text-white shadow-lg shadow-forest/25 hover:bg-forest-light"
                  >
                    CUBA LAGI
                  </button>
                )}
              </>
            )}
          </div>
        </div>

        <AnswerReview review={result.review} questions={questions} />
      </div>
    );
  }

  if (!q) {
    return <Alert>Kuiz ini belum mempunyai soalan.</Alert>;
  }

  return (
    <div>
      <div className="card-pop p-4 md:p-5">
        <div className="flex flex-wrap items-center justify-between gap-2 text-xs font-semibold text-slate-500">
          <span className="rounded-full bg-grape/10 px-3 py-1 text-grape">
            🧠 {title} • Soalan {idx + 1} / {questions.length}
          </span>
          <span className="rounded-full bg-slate-100 px-3 py-1">
            Lulus: {passingScore}% • Dijawab: {answered}/{totalSub} item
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
            {submitting ? "Menghantar…" : "HANTAR KUIZ 🚀"}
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
