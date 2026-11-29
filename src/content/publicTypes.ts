/** Jenis kandungan awam yang dikongsi oleh semua kursus. */

export type SlideType = "TEXT" | "QUOTE" | "SUMMARY" | "ACTIVITY";

export type QuestionType =
  | "MCQ"
  | "TRUE_FALSE"
  | "FILL_BLANK"
  | "MATCHING"
  | "SUBJECTIVE";

export interface MatchingItem {
  key: string;
  text: string;
}

export interface Slide {
  id: string;
  title: string;
  type: SlideType;
  body: string[];
  arabic?: string;
  sourcePage?: string;
  standard?: string;
  image?: string;
  imageAlt?: string;
  narration?: string;
}

export interface Question {
  id: string;
  type?: QuestionType;
  question: string;
  optionA: string;
  optionB: string;
  optionC: string;
  optionD: string;
  wordBank?: string[];
  leftItems?: MatchingItem[];
  rightItems?: MatchingItem[];
  maxPoints?: number;
  subQuestionCount?: number;
  points?: number;
}

export interface Quiz {
  id: string;
  title: string;
  passingScore: number;
  questions: Question[];
}

export interface Module {
  id: string;
  num: string;
  title: string;
  description: string;
  order: number;
  estimatedMinutes: number;
  slides: Slide[];
  quiz: Quiz;
  coverImage?: string;
  coverAlt?: string;
}

export interface CourseInfo {
  id: string;
  title: string;
  subtitle: string;
  description: string;
  classPrefix: string;
  /** Imej templat sijil dalam folder public. */
  certificateTemplate?: string;
  /** FULL = app menindih semua teks; FIELDS = app hanya isi ruang kosong. */
  certificateMode?: "FULL" | "FIELDS";
}
