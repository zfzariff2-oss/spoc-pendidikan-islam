import { useEffect, useMemo, useState } from "react";
import { useAuth } from "@/context/AuthContext";
import { supabase } from "@/lib/supabase";
import { findQuiz } from "@/content/publicCourses";
import { matchesFormAndClass, type FormLevel } from "@/lib/classes";
import type {
  AdminAttempts,
  AdminFinalAttempt,
  FinalAnalysisData,
} from "@/lib/types";
import { cn, formatDateTimeMY, formatDuration } from "@/lib/utils";
import AdminShell from "@/components/AdminShell";
import AdminFilters from "@/components/AdminFilters";
import FinalAnalysis from "@/components/FinalAnalysis";
import { Alert, Card, EmptyState, Loading, PageHeader } from "@/components/ui";

function quizTitle(quizId: string): string {
  return findQuiz(quizId)?.quiz.title ?? quizId;
}

export default function AdminResultsPage() {
  const { profile } = useAuth();
  const isTeacher = profile?.role === "TEACHER";
  const [data, setData] = useState<AdminAttempts | null>(null);
  const [analysis, setAnalysis] = useState<FinalAnalysisData | null>(null);
  const [loading, setLoading] = useState(true);
  const [analysisLoading, setAnalysisLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [analysisError, setAnalysisError] = useState<string | null>(null);
  const [form, setForm] = useState<FormLevel | "">("");
  const [className, setClassName] = useState("");

  useEffect(() => {
    let cancelled = false;

    supabase
      .rpc("admin_list_attempts")
      .then(({ data: result, error: rpcError }) => {
        if (cancelled) return;
        if (rpcError) setError(rpcError.message);
        else setData(result as AdminAttempts);
        setLoading(false);
      });

    supabase
      .rpc("admin_final_analysis")
      .then(({ data: result, error: rpcError }) => {
        if (cancelled) return;
        if (rpcError) setAnalysisError(rpcError.message);
        else setAnalysis(result as FinalAnalysisData);
        setAnalysisLoading(false);
      });

    return () => {
      cancelled = true;
    };
  }, []);

  const filteredFinal = useMemo(
    () =>
      (data?.final_attempts ?? []).filter((attempt) =>
        matchesFormAndClass(attempt.class_name, form, className),
      ),
    [data, form, className],
  );

  const filteredModules = useMemo(
    () =>
      (data?.module_attempts ?? []).filter((attempt) =>
        matchesFormAndClass(attempt.class_name, form, className),
      ),
    [data, form, className],
  );

  const rankedFinal = useMemo(() => {
    const groups = new Map<string, AdminFinalAttempt[]>();
    for (const attempt of filteredFinal) {
      const key = attempt.course_id ?? attempt.course_title ?? "Lain-lain";
      const list = groups.get(key) ?? [];
      list.push(attempt);
      groups.set(key, list);
    }
    return Array.from(groups.entries())
      .sort(([a], [b]) => a.localeCompare(b))
      .flatMap(([, list]) =>
        [...list]
          .sort(
            (a, b) =>
              b.score - a.score ||
              a.duration_seconds - b.duration_seconds ||
              new Date(a.submitted_at).getTime() - new Date(b.submitted_at).getTime(),
          )
          .map((attempt, index) => ({ ...attempt, rank: index + 1 })),
      ) as (AdminFinalAttempt & { rank: number })[];
  }, [filteredFinal]);

  return (
    <AdminShell>
      <PageHeader
        kicker="KEPUTUSAN"
        title="Keputusan"
        desc="Semua percubaan kuiz modul, pentaksiran akhir dan analisis soalan pelajar."
      />
      <AdminFilters
        form={form}
        className={className}
        onFormChange={setForm}
        onClassNameChange={setClassName}
        allowedClasses={isTeacher ? profile?.assigned_classes : undefined}
        summary={`${filteredFinal.length} daripada ${(data?.final_attempts ?? []).length} rekod pentaksiran akhir • ${filteredModules.length} daripada ${(data?.module_attempts ?? []).length} percubaan kuiz dipaparkan.`}
      />
      {loading ? (
        <Loading text="Memuatkan keputusan…" />
      ) : error || !data ? (
        <div className="mt-6">
          <Alert>{error ?? "Keputusan tidak dapat dimuatkan."}</Alert>
        </div>
      ) : (
        <div className="mt-6 grid gap-6">
          <Card>
            <h2 className="font-display text-xl font-extrabold text-slate-900">📝 Pentaksiran Akhir</h2>
            {rankedFinal.length === 0 ? (
              <p className="mt-2 text-sm text-slate-400">
                {data.final_attempts.length === 0
                  ? "Belum ada pelajar menghantar pentaksiran."
                  : "Tiada rekod pentaksiran untuk tapisan ini."}
              </p>
            ) : (
              <div className="mt-3 overflow-x-auto">
                <table className="w-full text-sm">
                  <thead className="bg-forest text-white">
                    <tr>
                      <th className="px-3 py-2 text-center font-bold">Rank</th>
                      <th className="px-3 py-2 text-left font-bold">Nama</th>
                      <th className="px-3 py-2 text-left font-bold">Kelas</th>
                      <th className="px-3 py-2 text-left font-bold">Kursus</th>
                      <th className="px-3 py-2 text-center font-bold">Markah</th>
                      <th className="px-3 py-2 text-center font-bold">%</th>
                      <th className="px-3 py-2 text-center font-bold">Masa</th>
                      <th className="px-3 py-2 text-center font-bold">Sijil</th>
                      <th className="px-3 py-2 text-center font-bold">Tarikh</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-100">
                    {rankedFinal.map((a) => (
                      <tr key={a.id} className="even:bg-slate-50/70">
                        <td className="px-3 py-2 text-center font-bold">#{a.rank}</td>
                        <td className="px-3 py-2 font-semibold text-slate-800">{a.student_name ?? "—"}</td>
                        <td className="px-3 py-2 text-slate-500">{a.class_name ?? "—"}</td>
                        <td className="px-3 py-2 text-xs text-slate-500">{a.course_title ?? "—"}</td>
                        <td className="px-3 py-2 text-center text-forest">{a.score}/{a.total}</td>
                        <td className="px-3 py-2 text-center">{a.percentage}%</td>
                        <td className="px-3 py-2 text-center font-mono text-xs">{formatDuration(a.duration_seconds)}</td>
                        <td className="px-3 py-2 text-center font-mono text-[10px] text-slate-500">{a.certificate_number ?? "—"}</td>
                        <td className="px-3 py-2 text-center text-xs text-slate-400">{formatDateTimeMY(a.submitted_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </Card>

          <Card>
            <div className="flex flex-wrap items-start justify-between gap-2">
              <div>
                <h2 className="font-display text-xl font-extrabold text-slate-900">
                  📊 Analisis Pentaksiran Akhir
                </h2>
                <p className="mt-1 max-w-3xl text-sm leading-6 text-slate-500">
                  Taburan jawapan yang dipilih, jawapan setiap pelajar, serta Indeks Kesukaran
                  dan Indeks Diskriminasi bagi setiap soalan.
                </p>
              </div>
            </div>
            <div className="mt-4">
              <FinalAnalysis
                analysis={analysis}
                loading={analysisLoading}
                error={analysisError}
                form={form}
                className={className}
              />
            </div>
          </Card>

          <Card>
            <h2 className="font-display text-xl font-extrabold text-slate-900">🧠 Kuiz Modul</h2>
            {filteredModules.length === 0 ? (
              <EmptyState
                icon="🧠"
                title={
                  (data.module_attempts ?? []).length === 0
                    ? "Belum ada percubaan kuiz."
                    : "Tiada percubaan kuiz untuk tapisan ini."
                }
              />
            ) : (
              <div className="mt-3 overflow-x-auto">
                <table className="w-full text-sm">
                  <thead className="bg-grape text-white">
                    <tr>
                      <th className="px-3 py-2 text-left font-bold">Nama</th>
                      <th className="px-3 py-2 text-left font-bold">Kelas</th>
                      <th className="px-3 py-2 text-left font-bold">Kursus</th>
                      <th className="px-3 py-2 text-left font-bold">Kuiz</th>
                      <th className="px-3 py-2 text-center font-bold">Markah</th>
                      <th className="px-3 py-2 text-center font-bold">Status</th>
                      <th className="px-3 py-2 text-center font-bold">Tarikh</th>
                    </tr>
                  </thead>
                  <tbody className="divide-y divide-slate-100">
                    {filteredModules.map((a) => (
                      <tr key={a.id} className="even:bg-slate-50/70">
                        <td className="px-3 py-2 font-semibold text-slate-800">{a.student_name ?? "—"}</td>
                        <td className="px-3 py-2 text-slate-500">{a.class_name ?? "—"}</td>
                        <td className="px-3 py-2 text-xs text-slate-500">{a.course_title ?? "—"}</td>
                        <td className="px-3 py-2 text-xs text-slate-600">{quizTitle(a.quiz_id)}</td>
                        <td className="px-3 py-2 text-center font-bold">
                          {a.score}/{a.total} <span className="text-xs font-normal text-slate-400">({a.percentage}%)</span>
                        </td>
                        <td className="px-3 py-2 text-center">
                          <span className={cn("rounded-full px-2 py-0.5 text-[10px] font-bold", a.passed ? "bg-mint-light text-mint-dark" : "bg-coral-light text-coral-dark")}>
                            {a.passed ? "LULUS" : "GAGAL"}
                          </span>
                        </td>
                        <td className="px-3 py-2 text-center text-xs text-slate-400">{formatDateTimeMY(a.completed_at)}</td>
                      </tr>
                    ))}
                  </tbody>
                </table>
              </div>
            )}
          </Card>
        </div>
      )}
    </AdminShell>
  );
}
