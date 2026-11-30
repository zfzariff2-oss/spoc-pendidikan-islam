/**
 * Menjana kandungan awam + seed SQL untuk SEMUA kursus.
 * Jalankan: npm run generate:keys
 */
import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const here = path.dirname(fileURLToPath(import.meta.url));
const root = path.join(here, "..");

const { COURSE: T1_COURSE, MODULES: T1_MODULES, FINAL_QUIZ: T1_FINAL } =
  await import("../src/content/course.ts");
const { T2_COURSE, T2_MODULES, T2_FINAL_QUIZ } =
  await import("../src/content/ketaatanMalaikatCourse.ts");
const {
  IAF_COURSE,
  IAF_MODULES,
  IAF_FINAL_QUIZ,
} = await import("../src/content/islamAgamaFitrahCourse.ts");

const BUNDLES = [
  {
    course: IAF_COURSE,
    modules: IAF_MODULES,
    finalQuiz: IAF_FINAL_QUIZ,
    publicOut: "src/content/publicCourseIAF.ts",
    seedOut: "supabase/migrations/010_islam_agama_fitrah_seed.sql",
  },
  {
    course: T1_COURSE,
    modules: T1_MODULES,
    finalQuiz: T1_FINAL,
    publicOut: "src/content/publicCourse.ts",
    seedOut: "supabase/migrations/003_seed.sql",
  },
  {
    course: T2_COURSE,
    modules: T2_MODULES,
    finalQuiz: T2_FINAL_QUIZ,
    publicOut: "src/content/publicCourseT2.ts",
    seedOut: "supabase/migrations/007_t2_seed.sql",
  },
];

function q(value) {
  if (value === null || value === undefined) return "null";
  return `'${String(value).replace(/'/g, "''").replace(/\r?\n/g, " ")}'`;
}

function jsonb(value) {
  return `${q(JSON.stringify(value ?? null))}::jsonb`;
}

function arr(values) {
  return `array[${values.map((v) => q(v)).join(", ")}]::text[]`;
}

function publicQuestion(question) {
  const {
    correctAnswer,
    acceptedAnswers,
    correctPairs,
    rubric,
    modelAnswer,
    explanation,
    ...rest
  } = question;
  return rest;
}

function publicModules(modules) {
  return modules.map((m) => ({
    ...m,
    slides: m.slides,
    quiz: {
      ...m.quiz,
      questions: m.quiz.questions.map(publicQuestion),
    },
  }));
}

function publicFinal(finalQuiz) {
  return {
    ...finalQuiz,
    questions: finalQuiz.questions.map(publicQuestion),
  };
}

function questionType(question) {
  return question.type ?? "MCQ";
}

function subCount(question) {
  return (
    question.subQuestionCount ??
    (questionType(question) === "MATCHING" ? question.leftItems?.length ?? 1 : 1)
  );
}

function quizQuestionCount(quiz) {
  return quiz.questions.reduce((sum, question) => sum + subCount(question), 0);
}

function answerKey(question) {
  const type = questionType(question);
  if (type === "MCQ" || type === "TRUE_FALSE") {
    return { correct: question.correctAnswer };
  }
  if (type === "FILL_BLANK") {
    return {
      correct: question.correctAnswer,
      accepted: question.acceptedAnswers ?? [question.correctAnswer],
    };
  }
  if (type === "MATCHING") {
    return { pairs: question.correctPairs ?? {} };
  }
  if (type === "SUBJECTIVE") {
    return {
      model_answer: question.modelAnswer ?? "",
      rubric: question.rubric ?? [],
    };
  }
  return {};
}

function seedSql({ course, modules, finalQuiz }) {
  const lines = [];
  lines.push("-- ============================================================================");
  lines.push("-- AUTO-GENERATED oleh scripts/generate-answer-keys.mjs");
  lines.push(`-- Kursus: ${course.title} (${course.id})`);
  lines.push(
    course.id === "islam-agama-fitrah"
      ? "-- Jalankan selepas 001, 002, 004, 005, 006 dan 009."
      : "-- Jalankan selepas 001, 002, 004, 005 dan 006.",
  );
  lines.push("-- ============================================================================");
  lines.push("");
  lines.push(`-- Bersihkan metadata kursus ini sahaja (kemajuan pelajar tidak dipadam).`);
  lines.push(
    `delete from public.question_keys where quiz_id in (select id from public.course_quizzes where course_id = ${q(course.id)});`,
  );
  lines.push(`delete from public.course_quizzes where course_id = ${q(course.id)};`);
  lines.push(`delete from public.course_lessons where course_id = ${q(course.id)};`);
  lines.push("");

  lines.push("-- Metadata modul");
  for (const m of modules) {
    const slideIds = m.slides.map((s) => s.id);
    lines.push(
      `insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values (` +
        `${q(m.id)}, ${q(course.id)}, ${q(`${m.num}: ${m.title}`)}, ${m.order}, ${m.slides.length}, ${q(m.quiz.id)}, ${arr(slideIds)}) ` +
        `on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;`,
    );
  }
  lines.push("");

  lines.push("-- Metadata kuiz");
  for (const m of modules) {
    lines.push(
      `insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values (` +
        `${q(m.quiz.id)}, ${q(course.id)}, ${q(m.id)}, ${q(m.quiz.title)}, 'MODULE', ${m.quiz.passingScore}, ${quizQuestionCount(m.quiz)}) ` +
        `on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;`,
    );
  }
  lines.push(
    `insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values (` +
      `${q(finalQuiz.id)}, ${q(course.id)}, null, ${q(finalQuiz.title)}, 'FINAL', ${finalQuiz.passingScore}, ${quizQuestionCount(finalQuiz)}) ` +
      `on conflict (id) do update set course_id = excluded.course_id, lesson_id = null, title = excluded.title, kind = 'FINAL', passing_score = excluded.passing_score, question_count = excluded.question_count;`,
  );
  lines.push("");

  lines.push("-- Kunci jawapan kuiz modul");
  for (const m of modules) {
    for (const question of m.quiz.questions) {
      const type = questionType(question);
      lines.push(
        `insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values (` +
          `${q(question.id)}, ${q(m.quiz.id)}, 'MODULE', ${q(question.correctAnswer ?? null)}, ${jsonb(answerKey(question))}, ${q(type)}, ${q(question.question)}, ${question.points ?? question.maxPoints ?? 1}, ${subCount(question)}, ${q(question.explanation ?? "")}, ${q(question.modelAnswer ?? null)}, ${jsonb(question.rubric ?? null)}) ` +
          `on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;`,
      );
    }
  }
  lines.push("");

  lines.push("-- Kunci jawapan pentaksiran akhir");
  for (const question of finalQuiz.questions) {
    const type = questionType(question);
    lines.push(
      `insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values (` +
        `${q(question.id)}, ${q(finalQuiz.id)}, 'FINAL', ${q(question.correctAnswer ?? null)}, ${jsonb(answerKey(question))}, ${q(type)}, ${q(question.question)}, ${question.points ?? question.maxPoints ?? 1}, ${subCount(question)}, ${q(question.explanation ?? "")}, ${q(question.modelAnswer ?? null)}, ${jsonb(question.rubric ?? null)}) ` +
        `on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;`,
    );
  }
  lines.push("");
  lines.push("-- Pastikan tetapan lalai wujud.");
  lines.push(
    "insert into public.app_settings (key, value) values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '') on conflict (key) do nothing;",
  );
  lines.push("");
  return lines.join("\n");
}

function publicFile({ course, modules, finalQuiz }) {
  const publicModulesData = publicModules(modules);
  const publicFinalData = publicFinal(finalQuiz);

  return `/**
 * AUTO-GENERATED oleh scripts/generate-answer-keys.mjs.
 * JANGAN edit fail ini secara manual — ubah kandungan kursus dan jalankan
 * npm run generate:keys.
 *
 * Fail ini TIDAK mengandungi jawapan betul, rubrik atau model jawapan.
 */

import type {
  CourseInfo,
  Module,
  Quiz,
  Slide,
  Question,
  MatchingItem,
  QuestionType,
  SlideType,
} from "./publicTypes";

export type {
  CourseInfo,
  Module,
  Quiz,
  Slide,
  Question,
  MatchingItem,
  QuestionType,
  SlideType,
} from "./publicTypes";

const DATA = ${JSON.stringify(
    {
      COURSE: course,
      MODULES: publicModulesData,
      FINAL_QUIZ: publicFinalData,
    },
    null,
    2,
  )};

export const COURSE = DATA.COURSE as CourseInfo;
export const MODULES = DATA.MODULES as Module[];
export const FINAL_QUIZ = DATA.FINAL_QUIZ as Quiz;
export const FINAL_QUESTION_COUNT = FINAL_QUIZ.questions.reduce(
  (sum, question) => sum + (question.subQuestionCount ?? 1),
  0,
);

export function getModule(id: string): Module | undefined {
  return MODULES.find((m) => m.id === id);
}

export function getModuleByQuizId(quizId: string): Module | undefined {
  return MODULES.find((m) => m.quiz.id === quizId);
}

export function getSlide(moduleId: string, slideId: string): Slide | undefined {
  return getModule(moduleId)?.slides.find((s) => s.id === slideId);
}
`;
}

for (const bundle of BUNDLES) {
  const publicOut = path.join(root, bundle.publicOut);
  const seedOut = path.join(root, bundle.seedOut);
  fs.writeFileSync(publicOut, publicFile(bundle), "utf8");
  fs.writeFileSync(seedOut, seedSql(bundle), "utf8");
  console.log(`Ditulis: ${publicOut}`);
  console.log(`Ditulis: ${seedOut}`);
  console.log(
    `  ${bundle.course.title}: ${bundle.modules.length} modul, ` +
      `${bundle.modules.reduce((n, m) => n + m.quiz.questions.length, 0)} soalan kuiz, ` +
      `${bundle.finalQuiz.questions.length} soalan akhir.`,
  );
}
