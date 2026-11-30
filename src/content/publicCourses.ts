import * as IAF from "./publicCourseIAF";
import * as T1 from "./publicCourse";
import * as T2 from "./publicCourseT2";
import type { CourseInfo, Module, Quiz, Slide } from "./publicTypes";

export interface PublicCourse {
  course: CourseInfo;
  modules: Module[];
  finalQuiz: Quiz;
}

export const PUBLIC_COURSES: PublicCourse[] = [
  {
    course: IAF.COURSE,
    modules: IAF.MODULES,
    finalQuiz: IAF.FINAL_QUIZ,
  },
  {
    course: T1.COURSE,
    modules: T1.MODULES,
    finalQuiz: T1.FINAL_QUIZ,
  },
  {
    course: T2.COURSE,
    modules: T2.MODULES,
    finalQuiz: T2.FINAL_QUIZ,
  },
];

export function normalizeClassName(value: string | null | undefined): string {
  return (value ?? "").trim().replace(/\s+/g, " ").toUpperCase();
}

/** Kelas "1 ..." → Tingkatan 1; "2 ..." → Tingkatan 2. Lalai Tingkatan 1. */
export function courseForClass(
  className: string | null | undefined,
): PublicCourse {
  const prefix = normalizeClassName(className).split(" ")[0];
  return (
    PUBLIC_COURSES.find((course) => course.course.classPrefix === prefix) ??
    PUBLIC_COURSES[0]
  );
}

/** Kursus aktif pelajar: utamakan course_id daripada profil, kemudian kelas. */
export function courseForProfile(
  profile: { class_name?: string | null; course_id?: string | null } | null | undefined,
): PublicCourse {
  if (profile?.course_id) {
    const byId = getCourseById(profile.course_id);
    if (byId) return byId;
  }
  return courseForClass(profile?.class_name);
}

export function getCourseById(id: string): PublicCourse | undefined {
  return PUBLIC_COURSES.find((course) => course.course.id === id);
}

export function findModule(
  moduleId: string,
): { course: PublicCourse; module: Module } | undefined {
  for (const course of PUBLIC_COURSES) {
    const module = course.modules.find((m) => m.id === moduleId);
    if (module) return { course, module };
  }
  return undefined;
}

export function findQuiz(
  quizId: string,
):
  | { course: PublicCourse; module?: Module; quiz: Quiz }
  | undefined {
  for (const course of PUBLIC_COURSES) {
    if (course.finalQuiz.id === quizId) {
      return { course, quiz: course.finalQuiz };
    }
    for (const module of course.modules) {
      if (module.quiz.id === quizId) {
        return { course, module, quiz: module.quiz };
      }
    }
  }
  return undefined;
}

export function moduleById(moduleId: string): Module | undefined {
  return findModule(moduleId)?.module;
}

export function moduleByQuizId(quizId: string): Module | undefined {
  return findQuiz(quizId)?.module;
}

export function slideById(
  moduleId: string,
  slideId: string,
): Slide | undefined {
  return moduleById(moduleId)?.slides.find((slide) => slide.id === slideId);
}

export function finalQuizForClass(
  className: string | null | undefined,
): Quiz {
  return courseForClass(className).finalQuiz;
}

export function courseTitleForId(courseId: string | null | undefined): string {
  if (!courseId) return "SPOC Pendidikan Islam";
  return getCourseById(courseId)?.course.title ?? "SPOC Pendidikan Islam";
}
