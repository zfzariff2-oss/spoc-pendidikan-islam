import { useEffect, useMemo, useState } from "react";
import { cn } from "@/lib/utils";
import {
  buildFinalAnalysis,
  type DiscriminationTone,
  type DifficultyTone,
  type FinalQuestionAnalysis,
  type FinalStudentResponse,
} from "@/lib/finalAnalysis";
import type { FinalAnalysisData } from "@/lib/types";
import type { FormLevel } from "@/lib/classes";
import Modal from "./Modal";
import { Alert, EmptyState, Loading } from "./ui";

const DIFFICULTY_TONES: Record<DifficultyTone, string> = {
  hard: "bg-coral-light text-coral-dark",
  medium: "bg-sun-light text-sand-dark",
  easy: "bg-mint-light text-mint-dark",
  none: "bg-slate-100 text-slate-400",
};

const DISCRIMINATION_TONES: Record<DiscriminationTone, string> = {
  negative: "bg-coral text-white",
  weak: "bg-coral-light text-coral-dark",
  medium: "bg-sun-light text-sand-dark",
  good: "bg-sky-light text-sky-dark",
  excellent: "bg-mint-light text-mint-dark",
  none: "bg-slate-100 text-slate-400",
};

function typeLabel(type: string): string {
  switch (type) {
    case "MCQ":
      return "Objektif";
    case "TRUE_FALSE":
      return "Betul / Salah";
    case "FILL_BLANK":
      return "Isi Tempat Kosong";
    case "MATCHING":
      return "Padanan";
    case "SUBJECTIVE":
      return "Subjektif";
    default:
      return type;
  }
}

function indexLabel(value: number | null): string {
  return value === null ? "—" : value.toFixed(2);
}

function percentLabel(value: number): string {
  return `${Math.round(value)}%`;
}

function responseStatus(response: FinalStudentResponse): {
  label: string;
  className: string;
} {
  if (response.correct) {
    return { label: "Betul", className: "bg-mint-light text-mint-dark" };
  }
  if (response.awarded > 0) {
    return {
      label: `Sebahagian ${response.awarded}/${response.points}`,
      className: "bg-sun-light text-sand-dark",
    };
  }
  return { label: "Salah", className: "bg-coral-light text-coral-dark" };
}

function correctAnswerText(analysis: FinalQuestionAnalysis): string {
  const { question, content } = analysis;
  const correct = question.answer_key?.correct ?? question.correct_answer ?? "";

  if (question.question_type === "MCQ" || question.question_type === "TRUE_FALSE") {
    const option =
      correct.toUpperCase() === "A"
        ? content?.optionA
        : correct.toUpperCase() === "B"
          ? content?.optionB
          : correct.toUpperCase() === "C"
            ? content?.optionC
            : correct.toUpperCase() === "D"
              ? content?.optionD
              : "";
    return option ? `${correct} — ${option}` : correct || "—";
  }

  if (question.question_type === "FILL_BLANK") {
    const accepted = question.answer_key?.accepted;
    return accepted && accepted.length > 0 ? accepted.join(" / ") : correct || "—";
  }

  if (question.question_type === "MATCHING") {
    const pairs = question.answer_key?.pairs ?? {};
    const leftItems = content?.leftItems ?? [];
    const rightItems = content?.rightItems ?? [];
    const parts = Object.entries(pairs).map(([leftKey, rightKey]) => {
      const left = leftItems.find((item) => item.key === leftKey)?.text ?? leftKey;
      const right = rightItems.find((item) => item.key === rightKey)?.text ?? rightKey;
      return `${left} → ${right}`;
    });
    return parts.length > 0 ? parts.join("\n") : "—";
  }

  return "Jawapan subjektif disemak oleh guru.";
}

function BreakdownBars({ analysis }: { analysis: FinalQuestionAnalysis }) {
  if (analysis.matching.length > 0) {
    return (
      <div className="grid gap-4">
        {analysis.matching.map((row) => (
          <div key={row.leftKey} className="rounded-2xl border border-slate-200 bg-white p-4">
            <p className="text-sm font-bold text-slate-800">
              {row.leftKey}. {row.leftText}
            </p>
            <div className="mt-3 grid gap-2">
              {row.choices.map((choice) => (
                <div
                  key={`${row.leftKey}-${choice.key}`}
                  className={cn(
                    "rounded-xl border px-3 py-2",
                    choice.correct
                      ? "border-mint/40 bg-mint-light/60"
                      : "border-slate-100 bg-slate-50/60",
                  )}
                >
                  <div className="flex items-center justify-between gap-3 text-xs">
                    <span className={cn("font-semibold", choice.correct ? "text-mint-dark" : "text-slate-600")}>
                      {choice.key}. {choice.label}
                      {choice.correct && " ✓"}
                    </span>
                    <span className="shrink-0 font-bold text-slate-500">
                      {choice.count} ({choice.percentage}%)
                    </span>
                  </div>
                  <div className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-white">
                    <div
                      className={cn("h-full rounded-full", choice.correct ? "bg-mint" : "bg-sky")}
                      style={{ width: `${Math.min(100, choice.percentage)}%` }}
                    />
                  </div>
                </div>
              ))}
            </div>
          </div>
        ))}
      </div>
    );
  }

  if (analysis.breakdown.length === 0) {
    return <p className="text-sm text-slate-400">Tiada taburan jawapan direkodkan.</p>;
  }

  return (
    <div className="grid gap-2">
      {analysis.breakdown.map((option) => (
        <div
          key={option.key}
          className={cn(
            "rounded-xl border px-3 py-2",
            option.correct ? "border-mint/40 bg-mint-light/60" : "border-slate-100 bg-slate-50/60",
          )}
        >
          <div className="flex items-start justify-between gap-3 text-xs">
            <span className={cn("min-w-0 font-semibold", option.correct ? "text-mint-dark" : "text-slate-600")}>
              {option.key}. {option.label}
              {option.correct && " ✓"}
            </span>
            <span className="shrink-0 font-bold text-slate-500">
              {option.count} ({option.percentage}%)
            </span>
          </div>
          <div className="mt-1.5 h-1.5 overflow-hidden rounded-full bg-white">
            <div
              className={cn("h-full rounded-full", option.correct ? "bg-mint" : "bg-sky")}
              style={{ width: `${Math.min(100, option.percentage)}%` }}
            />
          </div>
        </div>
      ))}
    </div>
  );
}

function QuestionDetail({ analysis }: { analysis: FinalQuestionAnalysis }) {
  return (
    <div className="grid gap-5">
      <div className="rounded-2xl border border-slate-200 bg-slate-50/80 p-4">
        <p className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400">
          Soalan
        </p>
        <p className="mt-1 whitespace-pre-wrap text-sm leading-6 text-slate-700">
          {analysis.question.question_text}
        </p>
      </div>

      <div className="grid gap-3 sm:grid-cols-4">
        <div className="rounded-2xl border border-slate-200 bg-white p-3 text-center">
          <p className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400">Kesukaran</p>
          <p className="font-display mt-1 text-xl font-extrabold text-slate-800">{indexLabel(analysis.difficulty)}</p>
          <span className={cn("mt-1 inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", DIFFICULTY_TONES[analysis.difficultyTone])}>
            {analysis.difficultyLabel}
          </span>
        </div>
        <div className="rounded-2xl border border-slate-200 bg-white p-3 text-center">
          <p className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400">Diskriminasi</p>
          <p className="font-display mt-1 text-xl font-extrabold text-slate-800">{indexLabel(analysis.discrimination)}</p>
          <span className={cn("mt-1 inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", DISCRIMINATION_TONES[analysis.discriminationTone])}>
            {analysis.discriminationLabel}
          </span>
        </div>
        <div className="rounded-2xl border border-slate-200 bg-white p-3 text-center">
          <p className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400">Ketepatan</p>
          <p className="font-display mt-1 text-xl font-extrabold text-slate-800">{percentLabel(analysis.accuracy)}</p>
          <p className="mt-1 text-[10px] font-bold text-slate-400">
            {analysis.correctCount}/{analysis.responses.length} betul
          </p>
        </div>
        <div className="rounded-2xl border border-slate-200 bg-white p-3 text-center">
          <p className="text-[10px] font-extrabold uppercase tracking-widest text-slate-400">Dijawab</p>
          <p className="font-display mt-1 text-xl font-extrabold text-slate-800">{analysis.answered}</p>
          <p className="mt-1 text-[10px] font-bold text-slate-400">daripada {analysis.responses.length}</p>
        </div>
      </div>

      <div>
        <p className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400">
          Jawapan betul
        </p>
        <p className="mt-1 whitespace-pre-wrap rounded-2xl border border-mint/30 bg-mint-light/50 px-4 py-3 text-sm font-semibold text-mint-dark">
          {correctAnswerText(analysis)}
        </p>
      </div>

      <div>
        <p className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400">
          Taburan jawapan dipilih
        </p>
        <div className="mt-2">
          <BreakdownBars analysis={analysis} />
        </div>
      </div>

      <div>
        <div className="flex flex-wrap items-center justify-between gap-2">
          <p className="text-[10px] font-extrabold uppercase tracking-[0.16em] text-slate-400">
            Jawapan setiap pelajar
          </p>
          <p className="text-[10px] font-semibold text-slate-400">
            {analysis.responses.length} pelajar
          </p>
        </div>
        <div className="mt-2 max-h-80 overflow-auto rounded-2xl border border-slate-200">
          <table className="w-full text-xs">
            <thead className="sticky top-0 bg-slate-100 text-slate-500">
              <tr>
                <th className="px-3 py-2 text-left font-bold">Nama</th>
                <th className="px-3 py-2 text-left font-bold">Kelas</th>
                <th className="px-3 py-2 text-left font-bold">Jawapan</th>
                <th className="px-3 py-2 text-center font-bold">Markah</th>
                <th className="px-3 py-2 text-center font-bold">Status</th>
              </tr>
            </thead>
            <tbody className="divide-y divide-slate-100 bg-white">
              {analysis.responses.map((response) => {
                const status = responseStatus(response);
                return (
                  <tr key={response.attemptId}>
                    <td className="px-3 py-2 font-semibold text-slate-700">{response.studentName}</td>
                    <td className="px-3 py-2 text-slate-500">{response.className}</td>
                    <td className="max-w-[18rem] whitespace-pre-wrap break-words px-3 py-2 text-slate-600">
                      {response.answerText || "—"}
                    </td>
                    <td className="px-3 py-2 text-center font-bold text-slate-600">
                      {response.awarded}/{response.points}
                    </td>
                    <td className="px-3 py-2 text-center">
                      <span className={cn("inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", status.className)}>
                        {status.label}
                      </span>
                    </td>
                  </tr>
                );
              })}
            </tbody>
          </table>
        </div>
      </div>
    </div>
  );
}

export default function FinalAnalysis({
  analysis,
  loading,
  error,
  form,
  className,
}: {
  analysis: FinalAnalysisData | null;
  loading: boolean;
  error: string | null;
  form: FormLevel | "";
  className: string;
}) {
  const [selected, setSelected] = useState<FinalQuestionAnalysis | null>(null);

  useEffect(() => {
    setSelected(null);
  }, [form, className]);

  const courses = useMemo(
    () => (analysis ? buildFinalAnalysis(analysis, form, className) : []),
    [analysis, form, className],
  );

  if (loading) {
    return <Loading text="Mengira analisis pentaksiran…" />;
  }

  if (error) {
    return (
      <Alert kind="info">
        Analisis belum tersedia. Jalankan migrasi <b>008_admin_final_analysis.sql</b> di
        Supabase SQL Editor, kemudian muat semula halaman ini.
        <span className="mt-1 block text-xs opacity-70">{error}</span>
      </Alert>
    );
  }

  if (!analysis || courses.length === 0) {
    return (
      <EmptyState
        icon="📊"
        title="Belum ada data untuk analisis."
        desc="Analisis akan muncul selepas pelajar menghantar pentaksiran akhir bagi tapisan ini."
      />
    );
  }

  return (
    <>
      <div className="grid gap-5">
        {courses.map((course) => (
          <div key={course.courseId} className="rounded-3xl border border-slate-200 bg-white/80 p-4 shadow-sm md:p-5">
            <div className="flex flex-wrap items-start justify-between gap-3">
              <div>
                <h3 className="font-display text-lg font-extrabold text-slate-900">{course.courseTitle}</h3>
                <p className="mt-0.5 text-xs text-slate-400">
                  Analisis bagi {course.questions.length} soalan pentaksiran akhir
                </p>
              </div>
              <div className="flex flex-wrap gap-2 text-center">
                <div className="rounded-xl bg-forest/10 px-3 py-2">
                  <p className="text-[9px] font-extrabold uppercase tracking-widest text-forest/60">Pelajar</p>
                  <p className="font-display text-lg font-extrabold text-forest">{course.attempts.length}</p>
                </div>
                <div className="rounded-xl bg-sky-light px-3 py-2">
                  <p className="text-[9px] font-extrabold uppercase tracking-widest text-sky-dark/60">Purata</p>
                  <p className="font-display text-lg font-extrabold text-sky-dark">
                    {course.averagePercentage.toFixed(1)}%
                  </p>
                </div>
              </div>
            </div>

            <div className="mt-4 overflow-x-auto">
              <table className="w-full text-xs">
                <thead className="bg-slate-100 text-slate-500">
                  <tr>
                    <th className="px-3 py-2 text-center font-bold">#</th>
                    <th className="px-3 py-2 text-left font-bold">Soalan</th>
                    <th className="px-3 py-2 text-left font-bold">Jenis</th>
                    <th className="px-3 py-2 text-center font-bold">Markah</th>
                    <th className="px-3 py-2 text-center font-bold">Betul</th>
                    <th className="px-3 py-2 text-center font-bold">Ketepatan</th>
                    <th className="px-3 py-2 text-center font-bold">Kesukaran</th>
                    <th className="px-3 py-2 text-center font-bold">Diskriminasi</th>
                    <th className="px-3 py-2 text-center font-bold">Jawapan</th>
                  </tr>
                </thead>
                <tbody className="divide-y divide-slate-100">
                  {course.questions.map((analysisQuestion, index) => (
                    <tr key={analysisQuestion.question.question_id} className="align-top even:bg-slate-50/60">
                      <td className="px-3 py-3 text-center font-bold text-slate-400">{index + 1}</td>
                      <td className="max-w-sm px-3 py-3">
                        <p className="line-clamp-2 font-semibold text-slate-700">
                          {analysisQuestion.question.question_text}
                        </p>
                      </td>
                      <td className="whitespace-nowrap px-3 py-3 text-slate-500">
                        {typeLabel(analysisQuestion.question.question_type)}
                      </td>
                      <td className="px-3 py-3 text-center font-semibold text-slate-600">
                        {analysisQuestion.question.points}
                      </td>
                      <td className="px-3 py-3 text-center text-slate-600">
                        {analysisQuestion.correctCount}/{analysisQuestion.responses.length}
                      </td>
                      <td className="px-3 py-3 text-center font-bold text-slate-700">
                        {percentLabel(analysisQuestion.accuracy)}
                      </td>
                      <td className="px-3 py-3 text-center">
                        <span className={cn("inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", DIFFICULTY_TONES[analysisQuestion.difficultyTone])}>
                          {indexLabel(analysisQuestion.difficulty)} · {analysisQuestion.difficultyLabel}
                        </span>
                      </td>
                      <td className="px-3 py-3 text-center">
                        <span className={cn("inline-block rounded-full px-2 py-0.5 text-[10px] font-bold", DISCRIMINATION_TONES[analysisQuestion.discriminationTone])}>
                          {indexLabel(analysisQuestion.discrimination)} · {analysisQuestion.discriminationLabel}
                        </span>
                      </td>
                      <td className="px-3 py-3 text-center">
                        <button
                          type="button"
                          onClick={() => setSelected(analysisQuestion)}
                          className="rounded-full bg-forest/10 px-3 py-1 text-[10px] font-bold text-forest hover:bg-forest hover:text-white"
                        >
                          Lihat
                        </button>
                      </td>
                    </tr>
                  ))}
                </tbody>
              </table>
            </div>
          </div>
        ))}
      </div>

      <div className="mt-4 rounded-2xl border border-slate-200 bg-slate-50/80 p-4 text-xs leading-6 text-slate-500">
        <p>
          <b>Indeks Kesukaran (p)</b> = jumlah markah diperoleh ÷ (bilangan pelajar × markah
          penuh soalan). Nilai &lt; 0.30 = Sukar, 0.30–0.70 = Sederhana, &gt; 0.70 = Mudah.
        </p>
        <p>
          <b>Indeks Diskriminasi (D)</b> = purata skor ternormalisasi kumpulan 27% teratas
          (mengikut markah keseluruhan) − kumpulan 27% terbawah. Nilai ≥ 0.40 = Sangat Baik,
          0.30–0.39 = Baik, 0.20–0.29 = Sederhana, 0.00–0.19 = Lemah, &lt; 0 = Negatif. Nilai —
          ditunjukkan apabila kurang daripada 4 pelajar menjawab.
        </p>
      </div>

      <Modal
        open={selected !== null}
        onClose={() => setSelected(null)}
        title="Analisis Jawapan Soalan"
        description={
          selected
            ? `${selected.question.course_title} • ${typeLabel(selected.question.question_type)} • ${selected.question.points} markah`
            : undefined
        }
        size="lg"
      >
        {selected && <QuestionDetail analysis={selected} />}
      </Modal>
    </>
  );
}
