/**
 * Pengiraan analisis pentaksiran akhir:
 *  - taburan jawapan pelajar
 *  - Indeks Kesukaran (p)
 *  - Indeks Diskriminasi (D)
 */
import { findQuiz } from "@/content/publicCourses";
import type { Question } from "@/content/publicTypes";
import { matchesFormAndClass, type FormLevel } from "./classes";
import type {
  FinalAnalysisAttempt,
  FinalAnalysisData,
  FinalAnalysisQuestion,
} from "./types";

export type DifficultyTone = "hard" | "medium" | "easy" | "none";
export type DiscriminationTone =
  | "negative"
  | "weak"
  | "medium"
  | "good"
  | "excellent"
  | "none";

export interface FinalBreakdownOption {
  key: string;
  label: string;
  count: number;
  percentage: number;
  correct: boolean;
}

export interface FinalMatchingBreakdown {
  leftKey: string;
  leftText: string;
  choices: FinalBreakdownOption[];
}

export interface FinalStudentResponse {
  attemptId: string;
  studentId: string;
  studentName: string;
  className: string;
  answerText: string;
  givenPairs: Record<string, string> | null;
  awarded: number;
  points: number;
  correct: boolean;
}

export interface FinalQuestionAnalysis {
  question: FinalAnalysisQuestion;
  content?: Question;
  answered: number;
  correctCount: number;
  accuracy: number;
  difficulty: number | null;
  difficultyLabel: string;
  difficultyTone: DifficultyTone;
  discrimination: number | null;
  discriminationLabel: string;
  discriminationTone: DiscriminationTone;
  breakdown: FinalBreakdownOption[];
  matching: FinalMatchingBreakdown[];
  responses: FinalStudentResponse[];
}

export interface FinalCourseAnalysis {
  courseId: string;
  courseTitle: string;
  attempts: FinalAnalysisAttempt[];
  questions: FinalQuestionAnalysis[];
  averagePercentage: number;
}

function normalize(value: string): string {
  return value
    .trim()
    .toLowerCase()
    .replace(/\s+/g, " ")
    .replace(/[.,;:!?]+$/g, "");
}

function asString(value: unknown): string {
  if (typeof value === "string") return value;
  if (typeof value === "number") return String(value);
  return "";
}

function asPairs(value: unknown): Record<string, string> | null {
  if (!value || typeof value !== "object" || Array.isArray(value)) return null;
  const entries = Object.entries(value as Record<string, unknown>).filter(
    (entry): entry is [string, string] => typeof entry[1] === "string",
  );
  return entries.length > 0 ? Object.fromEntries(entries) : null;
}

function correctAnswerFor(question: FinalAnalysisQuestion): string {
  return question.answer_key?.correct ?? question.correct_answer ?? "";
}

function acceptedAnswersFor(question: FinalAnalysisQuestion): string[] {
  const accepted = question.answer_key?.accepted;
  return accepted && accepted.length > 0 ? accepted : [correctAnswerFor(question)];
}

function rawAwarded(question: FinalAnalysisQuestion, raw: unknown): number {
  if (question.question_type === "MCQ" || question.question_type === "TRUE_FALSE") {
    return normalize(asString(raw)) === normalize(correctAnswerFor(question))
      ? question.points
      : 0;
  }

  if (question.question_type === "FILL_BLANK") {
    const given = normalize(asString(raw));
    return acceptedAnswersFor(question).some((answer) => normalize(answer) === given)
      ? question.points
      : 0;
  }

  if (question.question_type === "MATCHING") {
    const pairs = asPairs(raw) ?? {};
    const correctPairs = question.answer_key?.pairs ?? {};
    const total = Object.keys(correctPairs).length;
    if (total === 0) return 0;
    const correct = Object.keys(correctPairs).filter(
      (key) => normalize(pairs[key] ?? "") === normalize(correctPairs[key] ?? ""),
    ).length;
    return (question.points * correct) / total;
  }

  return 0;
}

function answerTextFor(
  question: FinalAnalysisQuestion,
  raw: unknown,
  reviewPairs: Record<string, string> | null,
  reviewGiven: string | undefined,
): string {
  if (reviewGiven) return reviewGiven;
  if (reviewPairs && Object.keys(reviewPairs).length > 0) {
    return Object.entries(reviewPairs)
      .map(([left, right]) => `${left} → ${right}`)
      .join(" · ");
  }
  if (question.question_type === "MATCHING") {
    const pairs = asPairs(raw) ?? {};
    return Object.entries(pairs)
      .map(([left, right]) => `${left} → ${right}`)
      .join(" · ");
  }
  return asString(raw);
}

function difficultyMeta(value: number | null): {
  label: string;
  tone: DifficultyTone;
} {
  if (value === null) return { label: "—", tone: "none" };
  if (value < 0.3) return { label: "Sukar", tone: "hard" };
  if (value <= 0.7) return { label: "Sederhana", tone: "medium" };
  return { label: "Mudah", tone: "easy" };
}

function discriminationMeta(value: number | null): {
  label: string;
  tone: DiscriminationTone;
} {
  if (value === null) return { label: "—", tone: "none" };
  if (value < 0) return { label: "Negatif", tone: "negative" };
  if (value < 0.2) return { label: "Lemah", tone: "weak" };
  if (value < 0.3) return { label: "Sederhana", tone: "medium" };
  if (value < 0.4) return { label: "Baik", tone: "good" };
  return { label: "Sangat Baik", tone: "excellent" };
}

function buildBreakdown(
  question: FinalAnalysisQuestion,
  content: Question | undefined,
  responses: FinalStudentResponse[],
): {
  breakdown: FinalBreakdownOption[];
  matching: FinalMatchingBreakdown[];
} {
  const total = responses.length || 1;

  if (question.question_type === "MATCHING") {
    const correctPairs = question.answer_key?.pairs ?? {};
    const leftItems =
      content?.leftItems ??
      Object.keys(correctPairs).map((key) => ({ key, text: `Item ${key}` }));
    const rightItems =
      content?.rightItems ??
      Array.from(new Set(Object.values(correctPairs))).map((key) => ({
        key,
        text: key,
      }));

    const matching = leftItems.map((left) => {
      const counts = new Map<string, number>();
      for (const response of responses) {
        const selected = response.givenPairs?.[left.key];
        if (selected) counts.set(selected, (counts.get(selected) ?? 0) + 1);
      }

      const choices: FinalBreakdownOption[] = rightItems.map((right) => ({
        key: right.key,
        label: right.text,
        count: counts.get(right.key) ?? 0,
        percentage: Math.round(((counts.get(right.key) ?? 0) / total) * 100),
        correct:
          normalize(correctPairs[left.key] ?? "") === normalize(right.key),
      }));

      for (const [key, count] of counts) {
        if (choices.some((choice) => choice.key === key)) continue;
        choices.push({
          key,
          label: key,
          count,
          percentage: Math.round((count / total) * 100),
          correct: normalize(correctPairs[left.key] ?? "") === normalize(key),
        });
      }

      return { leftKey: left.key, leftText: left.text, choices };
    });

    return { breakdown: [], matching };
  }

  if (question.question_type === "MCQ" || question.question_type === "TRUE_FALSE") {
    const correctRaw = normalize(correctAnswerFor(question)).toUpperCase();
    const correctKey =
      question.question_type === "TRUE_FALSE"
        ? correctRaw === "BETUL" || correctRaw === "A"
          ? "A"
          : "B"
        : correctRaw;

    const counts = new Map<string, number>();
    for (const response of responses) {
      const raw = response.answerText.trim().toUpperCase();
      if (!raw) continue;
      const key =
        question.question_type === "TRUE_FALSE"
          ? raw === "BETUL" || raw === "A"
            ? "A"
            : raw === "SALAH" || raw === "B"
              ? "B"
              : raw
          : raw;
      counts.set(key, (counts.get(key) ?? 0) + 1);
    }

    const options = [
      { key: "A", label: content?.optionA ?? "A" },
      { key: "B", label: content?.optionB ?? "B" },
      { key: "C", label: content?.optionC ?? "" },
      { key: "D", label: content?.optionD ?? "" },
    ].filter((option) => option.label.trim().length > 0 || option.key === correctKey);

    return {
      breakdown: options.map((option) => ({
        key: option.key,
        label: option.label,
        count: counts.get(option.key) ?? 0,
        percentage: Math.round(((counts.get(option.key) ?? 0) / total) * 100),
        correct: option.key === correctKey,
      })),
      matching: [],
    };
  }

  const accepted = acceptedAnswersFor(question).map(normalize);
  const groups = new Map<
    string,
    { label: string; count: number; correct: boolean }
  >();

  for (const response of responses) {
    const label = response.answerText.trim();
    if (!label) continue;
    const key = normalize(label);
    const existing = groups.get(key);
    if (existing) {
      existing.count += 1;
    } else {
      groups.set(key, { label, count: 1, correct: accepted.includes(key) });
    }
  }

  return {
    breakdown: Array.from(groups.values())
      .sort((a, b) => b.count - a.count)
      .map((group) => ({
        key: group.label,
        label: group.label,
        count: group.count,
        percentage: Math.round((group.count / total) * 100),
        correct: group.correct,
      })),
    matching: [],
  };
}

function analyseQuestion(
  question: FinalAnalysisQuestion,
  attempts: FinalAnalysisAttempt[],
): FinalQuestionAnalysis {
  const content = findQuiz(question.quiz_id)?.quiz.questions.find(
    (item) => item.id === question.question_id,
  );

  const responses: FinalStudentResponse[] = attempts.map((attempt) => {
    const raw = attempt.answers?.[question.question_id];
    const review = attempt.review?.find(
      (item) => item.question_id === question.question_id,
    );
    const reviewPairs = review?.given_pairs ?? asPairs(raw);
    const answerText = answerTextFor(
      question,
      raw,
      reviewPairs,
      review?.given,
    );
    const awarded =
      typeof review?.awarded_points === "number"
        ? review.awarded_points
        : rawAwarded(question, raw);
    const points =
      typeof review?.points === "number" ? review.points : question.points;
    const correct =
      typeof review?.is_correct === "boolean"
        ? review.is_correct
        : awarded >= points;

    return {
      attemptId: attempt.id,
      studentId: attempt.student_id,
      studentName: attempt.student_name ?? "Pelajar",
      className: attempt.class_name ?? "—",
      answerText,
      givenPairs: reviewPairs,
      awarded,
      points,
      correct,
    };
  });

  const total = responses.length;
  const answered = responses.filter(
    (response) =>
      response.answerText.trim().length > 0 ||
      (response.givenPairs && Object.keys(response.givenPairs).length > 0),
  ).length;
  const correctCount = responses.filter((response) => response.correct).length;
  const accuracy = total > 0 ? (correctCount / total) * 100 : 0;

  const difficulty =
    total > 0 && question.points > 0
      ? responses.reduce((sum, response) => sum + response.awarded, 0) /
        (total * question.points)
      : null;

  let discrimination: number | null = null;
  if (total >= 4 && question.points > 0) {
    // Kumpulan atas/bawah ditentukan oleh markah keseluruhan pentaksiran,
    // kemudian dibandingkan skor ternormalisasi bagi soalan ini.
    const ranked = attempts
      .map((attempt, index) => ({
        index,
        percentage: attempt.percentage,
        score: attempt.score,
      }))
      .sort(
        (a, b) => b.percentage - a.percentage || b.score - a.score,
      );
    const groupSize = Math.max(1, Math.round(total * 0.27));
    const top = ranked.slice(0, groupSize);
    const bottom = ranked.slice(-groupSize);
    const average = (group: typeof ranked) =>
      group.reduce((sum, entry) => {
        const response = responses[entry.index];
        return (
          sum +
          (response.points > 0 ? response.awarded / response.points : 0)
        );
      }, 0) / group.length;
    discrimination = average(top) - average(bottom);
  }

  const difficultyInfo = difficultyMeta(difficulty);
  const discriminationInfo = discriminationMeta(discrimination);
  const { breakdown, matching } = buildBreakdown(question, content, responses);

  return {
    question,
    content,
    answered,
    correctCount,
    accuracy,
    difficulty,
    difficultyLabel: difficultyInfo.label,
    difficultyTone: difficultyInfo.tone,
    discrimination,
    discriminationLabel: discriminationInfo.label,
    discriminationTone: discriminationInfo.tone,
    breakdown,
    matching,
    responses,
  };
}

/** Tapis mengikut tingkatan/kelas dan bina analisis setiap kursus. */
export function buildFinalAnalysis(
  data: FinalAnalysisData,
  form: FormLevel | "",
  className: string,
): FinalCourseAnalysis[] {
  const attempts = data.attempts.filter((attempt) =>
    matchesFormAndClass(attempt.class_name, form, className),
  );

  const byCourse = new Map<string, FinalAnalysisAttempt[]>();
  for (const attempt of attempts) {
    const list = byCourse.get(attempt.course_id) ?? [];
    list.push(attempt);
    byCourse.set(attempt.course_id, list);
  }

  return Array.from(byCourse.entries())
    .map(([courseId, courseAttempts]) => {
      const questions = data.questions
        .filter((question) => question.course_id === courseId)
        .sort((a, b) =>
          a.question_id.localeCompare(b.question_id, undefined, {
            numeric: true,
          }),
        )
        .map((question) => analyseQuestion(question, courseAttempts));

      const averagePercentage =
        courseAttempts.length > 0
          ? courseAttempts.reduce(
              (sum, attempt) => sum + attempt.percentage,
              0,
            ) / courseAttempts.length
          : 0;

      return {
        courseId,
        courseTitle: courseAttempts[0]?.course_title ?? courseId,
        attempts: courseAttempts,
        questions,
        averagePercentage,
      };
    })
    .sort((a, b) => a.courseTitle.localeCompare(b.courseTitle));
}
