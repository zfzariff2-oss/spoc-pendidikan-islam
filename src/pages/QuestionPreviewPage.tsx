import { useEffect, useState } from "react";
import { Link } from "react-router-dom";
import { FINAL_QUIZ, MODULES } from "@/content/publicCourseT2";
import type { Question } from "@/content/publicTypes";
import { questionType } from "@/lib/quizAnswer";
import QuestionInput from "@/components/QuestionInput";
import type { AnswerMap } from "@/lib/quizAnswer";

const samples: { label: string; question: Question }[] = [
  {
    label: "Isi Tempat Kosong",
    question: MODULES[0].quiz.questions[0],
  },
  {
    label: "Padanan",
    question: MODULES[1].quiz.questions[0],
  },
  {
    label: "Betul / Salah",
    question: MODULES[2].quiz.questions[0],
  },
  {
    label: "Objektif A–D",
    question: FINAL_QUIZ.questions[0],
  },
];

export default function QuestionPreviewPage() {
  const [answers, setAnswers] = useState<AnswerMap>({});

  useEffect(() => {
    document.title = "Pratonton Soalan — Ketaatan Malaikat";
    return () => {
      document.title = "SPOC Pendidikan Islam — Tingkatan 1 & 2";
    };
  }, []);

  return (
    <div className="min-h-screen bg-[#f6faf9] px-4 py-8 sm:px-6">
      <div className="mx-auto w-full max-w-3xl">
        <div className="flex flex-wrap items-center justify-between gap-3">
          <div>
            <span className="inline-flex items-center gap-2 rounded-full bg-sun-light px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.2em] text-sand-dark">
              🧪 Pratonton Soalan
            </span>
            <h1 className="font-display mt-2 text-3xl font-extrabold text-slate-900">
              Format Kuiz Ketaatan Malaikat
            </h1>
            <p className="mt-1 text-sm text-slate-500">
              Uji paparan empat bentuk soalan objektif pada PC, tablet dan telefon.
            </p>
          </div>
          <Link
            to="/pratonton/ketaatan-malaikat"
            className="rounded-full border border-slate-200 bg-white px-4 py-2 text-xs font-bold text-slate-600 hover:border-forest/30 hover:text-forest"
          >
            ← Pratonton Visual
          </Link>
        </div>

        <div className="mt-6 space-y-5">
          {samples.map(({ label, question }) => (
            <section key={question.id} className="card-pop p-5 sm:p-6">
              <div className="flex flex-wrap items-center justify-between gap-2">
                <span className="rounded-full bg-forest/10 px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.16em] text-forest">
                  {label}
                </span>
                <span className="text-[11px] font-semibold text-slate-400">
                  {questionType(question)} • {question.id}
                </span>
              </div>
              <p className="font-display mt-3 text-lg font-extrabold leading-relaxed text-slate-900">
                {question.question.replace(/\{\{blank\}\}/g, "__________")}
              </p>
              <QuestionInput
                question={question}
                value={answers[question.id]}
                onChange={(value) =>
                  setAnswers((current) => ({ ...current, [question.id]: value }))
                }
              />
            </section>
          ))}
        </div>

        <pre className="mt-6 overflow-x-auto rounded-2xl bg-slate-900 p-4 text-xs text-mint-light">
          {JSON.stringify(answers, null, 2)}
        </pre>
      </div>
    </div>
  );
}
