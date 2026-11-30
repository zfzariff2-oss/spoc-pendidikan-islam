export type Role = "STUDENT" | "ADMIN" | "TEACHER";

export interface Profile {
  id: string;
  email: string;
  full_name: string | null;
  class_name: string | null;
  /** Kursus aktif pelajar (T1: Islam Agama Fitrah / Solat; T2: Ketaatan Malaikat). */
  course_id?: string | null;
  role: Role;
  profile_completed: boolean;
  created_at: string;
  /** Senarai kelas untuk guru; kosong bagi pelajar/admin. */
  assigned_classes: string[];
}

export interface TeacherAccessRow {
  email: string;
  full_name: string | null;
  status: "AKTIF" | "MENUNGGU" | "PERLU_SEMAK";
  classes: string[];
  created_at: string;
  updated_at: string;
}

export interface LessonProgress {
  lesson_id: string;
  title: string;
  order: number;
  total_slides: number;
  slides_viewed: number;
  percentage: number;
  quiz_passed: boolean;
  completed: boolean;
  /** Semua nota/slaid telah dilihat — kuiz modul dibuka. */
  slides_completed?: boolean;
  /** Modul ini dibuka berdasarkan modul sebelumnya yang telah selesai. */
  unlocked?: boolean;
}

export interface CertificateInfo {
  certificate_number: string;
  student_name?: string | null;
  class_name?: string | null;
  issued_at: string;
  score: number | null;
  total: number | null;
  duration_seconds: number | null;
  course_id?: string | null;
  course_title?: string | null;
  course_subtitle?: string | null;
}

export interface FinalState {
  status: "LOCKED" | "READY" | "IN_PROGRESS" | "PENDING_GRADING" | "SUBMITTED";
  attempt_id?: string;
  started_at?: string;
  submitted_at?: string;
  duration_seconds?: number;
  score?: number;
  total?: number;
  percentage?: number;
  certificate_number?: string;
  rank?: number;
  pending_count?: number;
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  locked_reason?: string;
}

export interface DashboardCourse {
  id: string;
  title: string;
  subtitle: string;
  description: string;
  class_prefix: string;
}

/** Kursus yang tersedia untuk pelajar daripada RPC list_my_courses(). */
export interface StudentCourse {
  id: string;
  title: string;
  subtitle: string;
  description: string;
  sort_order: number;
  is_active: boolean;
  completed: boolean;
  certificate_number: string | null;
  available: boolean;
}

export interface DashboardData {
  profile: Profile;
  course: DashboardCourse;
  lessons: LessonProgress[];
  completed_lessons: number;
  total_lessons: number;
  course_percentage: number;
  final: FinalState;
  certificate: CertificateInfo | null;
}

export interface ReviewItem {
  question_id: string;
  question_type?: string;
  correct_answer?: string | null;
  correct_pairs?: Record<string, string> | null;
  explanation?: string;
  is_correct: boolean;
  given: string;
  given_pairs?: Record<string, string> | null;
  awarded_points?: number;
  points?: number;
  pending?: boolean;
  feedback?: string;
}

export interface QuizSubmitResult {
  score: number;
  total: number;
  percentage: number;
  passed: boolean;
  passing_score: number;
  review: ReviewItem[];
  lesson_completed: boolean;
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  pending_count?: number;
}

export interface FinalSubmitResult {
  score: number;
  total: number;
  percentage: number;
  duration_seconds: number;
  certificate_number: string | null;
  rank: number | null;
  review: ReviewItem[];
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  pending_count?: number;
}

export interface LeaderboardEntry {
  rank: number;
  student_id: string;
  full_name: string;
  class_name: string;
  score: number;
  total: number;
  percentage: number;
  duration_seconds: number;
  submitted_at: string;
  course_id?: string;
  course_title?: string;
  is_me?: boolean;
}

export interface LeaderboardData {
  top: LeaderboardEntry[];
  me: LeaderboardEntry | null;
}

export interface AdminStudent {
  id: string;
  email: string;
  full_name: string | null;
  class_name: string | null;
  course_id?: string;
  course_title?: string;
  profile_completed: boolean;
  created_at: string;
  completed_lessons: number;
  total_lessons: number;
  final_score: number | null;
  final_total: number | null;
  final_duration: number | null;
  final_submitted_at: string | null;
  final_grading_status?: "AUTO" | "PENDING" | "GRADED" | null;
  certificate_number: string | null;
}

export interface AdminStats {
  students: number;
  completed_profiles: number;
  final_submitted: number;
  certificates: number;
  average_progress: number;
  modules?: number;
  courses?: number;
  pending_grading?: number;
  by_course?: {
    course_id: string;
    course_title: string;
    students: number;
    certificates: number;
  }[];
}

export interface AdminLessonRow {
  lesson_id: string;
  title: string;
  order: number;
  total_slides: number;
  slides_viewed: number;
  percentage: number;
  completed: boolean;
  completed_at: string | null;
}

export interface AdminStudentDetail {
  profile: {
    id: string;
    email: string;
    full_name: string | null;
    class_name: string | null;
    course_id?: string;
    profile_completed: boolean;
    created_at: string;
  };
  lessons: AdminLessonRow[];
  attempts: QuizAttemptRow[];
  final: {
    started_at: string;
    submitted_at: string | null;
    duration_seconds: number | null;
    score: number | null;
    total: number | null;
    percentage: number | null;
    certificate_number: string | null;
    rank: number | null;
    grading_status?: "AUTO" | "PENDING" | "GRADED" | null;
    pending_count?: number;
  } | null;
  certificate: CertificateInfo | null;
}

export interface AdminModuleAttempt {
  id: string;
  student_id: string;
  student_name: string | null;
  class_name: string | null;
  email?: string;
  course_id?: string;
  course_title?: string;
  quiz_id: string;
  quiz_title?: string;
  score: number;
  total: number;
  percentage: number;
  passed: boolean;
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  pending_count?: number;
  completed_at: string;
}

export interface AdminFinalAttempt {
  id: string;
  student_id: string;
  student_name: string | null;
  class_name: string | null;
  email?: string;
  course_id?: string;
  course_title?: string;
  score: number;
  total: number;
  percentage: number;
  duration_seconds: number;
  certificate_number: string | null;
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  pending_count?: number;
  submitted_at: string;
}

export interface AdminAttempts {
  module_attempts: AdminModuleAttempt[];
  final_attempts: AdminFinalAttempt[];
}

/** Kunci jawapan pentaksiran akhir (bentuk JSONB dari question_keys). */
export interface FinalAnswerKey {
  correct?: string;
  accepted?: string[];
  pairs?: Record<string, string>;
}

export interface FinalAnalysisQuestion {
  question_id: string;
  quiz_id: string;
  course_id: string;
  course_title: string;
  question_text: string;
  question_type: "MCQ" | "TRUE_FALSE" | "FILL_BLANK" | "MATCHING" | "SUBJECTIVE";
  points: number;
  correct_answer: string | null;
  answer_key: FinalAnswerKey | null;
}

export interface FinalAnalysisAttempt {
  id: string;
  student_id: string;
  student_name: string | null;
  class_name: string | null;
  course_id: string;
  course_title: string;
  submitted_at: string;
  score: number;
  total: number;
  percentage: number;
  answers: Record<string, unknown>;
  review: ReviewItem[];
}

export interface FinalAnalysisData {
  questions: FinalAnalysisQuestion[];
  attempts: FinalAnalysisAttempt[];
}

export interface AdminCertificateRow {
  certificate_number: string;
  student_id: string;
  student_name: string | null;
  class_name: string | null;
  email: string;
  issued_at: string;
  score: number | null;
  total: number | null;
  duration_seconds: number | null;
  course_id?: string;
  course_title?: string;
}

export interface QuizAttemptRow {
  id: string;
  quiz_id: string;
  score: number;
  total: number;
  percentage: number;
  passed: boolean;
  completed_at: string;
  grading_status?: "AUTO" | "PENDING" | "GRADED";
  pending_count?: number;
}

export interface PendingGradingItem {
  attempt_type: "QUIZ" | "FINAL";
  attempt_id: string;
  student_id: string;
  student_name: string | null;
  class_name: string | null;
  course_id: string;
  course_title: string;
  quiz_id: string;
  quiz_title: string;
  submitted_at: string;
  score: number;
  total: number;
  percentage: number;
  pending_count: number;
}

export interface PendingGradingData {
  module_attempts: PendingGradingItem[];
  final_attempts: PendingGradingItem[];
}

export interface GradingQuestion {
  question_id: string;
  question: string;
  type: string;
  max_points: number;
  answer: string;
  rubric: string[] | null;
  model_answer: string | null;
  awarded_points: number | null;
  feedback: string;
  graded: boolean;
}

export interface GradingAttemptDetail extends PendingGradingItem {
  questions: GradingQuestion[];
}
