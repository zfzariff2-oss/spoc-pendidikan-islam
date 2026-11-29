import type { Question, QuestionType } from "@/content/publicTypes";

export type AnswerValue = string | Record<string, string>;
export type AnswerMap = Record<string, AnswerValue>;
export type ChoiceKey = "A" | "B" | "C" | "D";

export function questionType(question: Question): QuestionType {
  return question.type ?? "MCQ";
}

export function questionSubCount(question: Question): number {
  if (question.subQuestionCount && question.subQuestionCount > 0) {
    return question.subQuestionCount;
  }
  if (questionType(question) === "MATCHING") {
    return question.leftItems?.length ?? 1;
  }
  return 1;
}

export function totalSubQuestions(questions: Question[]): number {
  return questions.reduce((sum, question) => sum + questionSubCount(question), 0);
}

export function isMatchingAnswer(
  value: AnswerValue | undefined,
): value is Record<string, string> {
  return !!value && typeof value === "object";
}

export function isChoiceKey(value: string): value is ChoiceKey {
  return value === "A" || value === "B" || value === "C" || value === "D";
}

export function optionText(question: Question, key: ChoiceKey): string {
  if (key === "A") return question.optionA;
  if (key === "B") return question.optionB;
  if (key === "C") return question.optionC;
  return question.optionD;
}

export function visibleOptions(question: Question): ChoiceKey[] {
  return (["A", "B", "C", "D"] as const).filter(
    (key) => optionText(question, key).trim().length > 0,
  );
}

export function answeredSubQuestions(
  question: Question,
  value: AnswerValue | undefined,
): number {
  const type = questionType(question);

  if (type === "MATCHING") {
    if (!isMatchingAnswer(value)) return 0;
    return (question.leftItems ?? []).filter((item) => {
      const picked = value[item.key];
      return typeof picked === "string" && picked.trim().length > 0;
    }).length;
  }

  if (type === "SUBJECTIVE") {
    return typeof value === "string" && value.trim().length >= 3 ? 1 : 0;
  }

  return typeof value === "string" && value.trim().length > 0 ? 1 : 0;
}

export function isAnswered(
  question: Question,
  value: AnswerValue | undefined,
): boolean {
  return answeredSubQuestions(question, value) >= questionSubCount(question);
}

export function answeredCount(
  questions: Question[],
  answers: AnswerMap,
): number {
  return questions.reduce(
    (sum, question) => sum + answeredSubQuestions(question, answers[question.id]),
    0,
  );
}

export function allAnswered(
  questions: Question[],
  answers: AnswerMap,
): boolean {
  return questions.every((question) => isAnswered(question, answers[question.id]));
}

export function choiceDisplay(value: string): string {
  return value.toUpperCase();
}

export function matchingPairs(
  question: Question,
  value: AnswerValue | undefined,
): { left: string; right: string }[] {
  if (!isMatchingAnswer(value)) return [];
  return (question.leftItems ?? [])
    .map((left) => {
      const rightKey = value[left.key] ?? "";
      const right = (question.rightItems ?? []).find((r) => r.key === rightKey);
      return rightKey
        ? { left: left.text, right: right?.text ?? rightKey }
        : null;
    })
    .filter((pair): pair is { left: string; right: string } => pair !== null);
}

export function answerForSpeech(
  question: Question,
  value: AnswerValue | undefined,
): string {
  const type = questionType(question);

  if (type === "MATCHING") {
    return matchingPairs(question, value)
      .map((pair) => `${pair.left}: ${pair.right}`)
      .join(". ");
  }

  return typeof value === "string" ? value : "";
}
