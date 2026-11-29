import type { Question, QuestionType } from "@/content/publicTypes";
import type { ReviewItem } from "@/lib/types";
import { optionText, questionType } from "@/lib/quizAnswer";
import { cn } from "@/lib/utils";

function rightText(question: Question | undefined, key: string | null | undefined): string {
  if (!key) return "—";
  return question?.rightItems?.find((item) => item.key === key)?.text ?? key;
}

function leftText(question: Question | undefined, key: string): string {
  return question?.leftItems?.find((item) => item.key === key)?.text ?? key;
}

function displayAnswer(
  question: Question | undefined,
  answer: string | null | undefined,
  type: QuestionType,
): string {
  if (!answer) return "—";
  if (type === "MCQ" && question && /^[A-D]$/i.test(answer)) {
    return `${answer.toUpperCase()}. ${optionText(question, answer.toUpperCase() as "A" | "B" | "C" | "D")}`;
  }
  return answer;
}

export default function AnswerReview({
  review,
  questions,
  title = "📋 Semakan Jawapan",
}: {
  review: ReviewItem[];
  questions: Question[];
  title?: string;
}) {
  return (
    <>
      <h2 className="font-display mt-8 text-2xl font-extrabold text-slate-900">{title}</h2>
      <ol className="mt-4 space-y-4">
        {review.map((item, index) => {
          const question = questions.find((q) => q.id === item.question_id);
          const type = (question ? questionType(question) : item.question_type ?? "MCQ") as QuestionType;
          const pending = !!item.pending;
          return (
            <li
              key={item.question_id}
              className={cn(
                "card-pop rounded-2xl border-l-4 p-5",
                pending ? "border-l-sun" : item.is_correct ? "border-l-mint" : "border-l-coral",
              )}
            >
              <p className="font-semibold text-slate-800">
                {index + 1}. {question?.question ?? item.question_id}
              </p>

              {type === "MATCHING" ? (
                <div className="mt-2 space-y-1.5 text-sm">
                  {Object.entries(item.given_pairs ?? {}).map(([leftKey, rightKey]) => {
                    const correctKey = item.correct_pairs?.[leftKey];
                    const ok = correctKey === rightKey;
                    return (
                      <p key={leftKey} className={ok ? "text-mint-dark" : "text-coral-dark"}>
                        <span className="font-semibold">{leftText(question, leftKey)}</span>
                        {" → "}
                        {rightText(question, rightKey)}
                        {ok ? " ✓" : ` ✗ (Betul: ${rightText(question, correctKey)})`}
                      </p>
                    );
                  })}
                  <p className="pt-1 text-xs font-semibold text-slate-400">
                    Markah: {item.awarded_points ?? 0} / {item.points ?? 0}
                  </p>
                </div>
              ) : pending ? (
                <div className="mt-2">
                  <p className="text-sm text-slate-600">
                    Jawapan anda: <span className="font-semibold">{item.given || "—"}</span>
                  </p>
                  <p className="mt-1 text-xs font-bold text-sun-dark">⏳ Menunggu semakan guru</p>
                </div>
              ) : type === "SUBJECTIVE" ? (
                <div className="mt-2">
                  <p className="whitespace-pre-wrap text-sm leading-6 text-slate-600">
                    Jawapan anda: <span className="font-semibold">{item.given || "—"}</span>
                  </p>
                  <p
                    className={cn(
                      "mt-1 text-xs font-bold",
                      item.is_correct ? "text-mint-dark" : "text-sun-dark",
                    )}
                  >
                    Markah: {item.awarded_points ?? 0} / {item.points ?? 0}
                    {item.feedback ? ` · ${item.feedback}` : ""}
                  </p>
                </div>
              ) : (
                <p className="mt-2 text-sm">
                  Jawapan anda:{" "}
                  <span className={cn("font-bold", item.is_correct ? "text-mint-dark" : "text-coral-dark")}>
                    {displayAnswer(question, item.given, type)}
                  </span>
                  {!item.is_correct && item.correct_answer && (
                    <>
                      {" "}• Jawapan betul:{" "}
                      <span className="font-bold text-mint-dark">
                        {displayAnswer(question, item.correct_answer, type)}
                      </span>
                    </>
                  )}{" "}
                  {item.is_correct ? "✓" : "✗"}
                </p>
              )}

              {item.explanation && !pending && (
                <p className="mt-2 rounded-xl bg-sun-light/70 px-3 py-2 text-sm text-slate-600">
                  💡 {item.explanation}
                </p>
              )}
            </li>
          );
        })}
      </ol>
    </>
  );
}
