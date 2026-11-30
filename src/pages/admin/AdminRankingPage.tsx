import { useEffect, useMemo, useState } from "react";
import { useAuth } from "@/context/AuthContext";
import { supabase } from "@/lib/supabase";
import { matchesFormAndClass, type FormLevel } from "@/lib/classes";
import type { LeaderboardEntry } from "@/lib/types";
import { cn, formatDateTimeMY, formatDuration } from "@/lib/utils";
import AdminShell from "@/components/AdminShell";
import AdminFilters from "@/components/AdminFilters";
import { Alert, EmptyState, Loading, PageHeader } from "@/components/ui";

export default function AdminRankingPage() {
  const { profile } = useAuth();
  const isTeacher = profile?.role === "TEACHER";
  const [rows, setRows] = useState<LeaderboardEntry[]>([]);
  const [loading, setLoading] = useState(true);
  const [error, setError] = useState<string | null>(null);
  const [form, setForm] = useState<FormLevel | "">("");
  const [className, setClassName] = useState("");

  useEffect(() => {
    let cancelled = false;
    supabase
      .rpc("admin_leaderboard")
      .then(({ data, error: rpcError }) => {
        if (cancelled) return;
        if (rpcError) setError(rpcError.message);
        else setRows((data as LeaderboardEntry[]) ?? []);
        setLoading(false);
      });
    return () => {
      cancelled = true;
    };
  }, []);

  const ranked = useMemo(() => {
    const groups = new Map<string, LeaderboardEntry[]>();
    for (const row of rows) {
      if (!matchesFormAndClass(row.class_name, form, className)) continue;
      const key = row.course_id ?? row.course_title ?? "Lain-lain";
      const list = groups.get(key) ?? [];
      list.push(row);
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
          .map((row, index) => ({ ...row, rank: index + 1 })),
      );
  }, [rows, form, className]);

  return (
    <AdminShell>
      <PageHeader
        kicker="RANKING PENUH"
        title="Ranking"
        desc="Semua pelajar yang telah menghantar pentaksiran akhir, disusun mengikut markah dan masa."
      />
      <AdminFilters
        form={form}
        className={className}
        onFormChange={setForm}
        onClassNameChange={setClassName}
        allowedClasses={isTeacher ? profile?.assigned_classes : undefined}
        summary={`${ranked.length} daripada ${rows.length} rekod ranking dipaparkan.`}
      />
      {loading ? (
        <Loading text="Memuatkan ranking…" />
      ) : error ? (
        <div className="mt-6">
          <Alert>{error}</Alert>
        </div>
      ) : rows.length === 0 ? (
        <div className="mt-6">
          <EmptyState icon="🏅" title="Belum ada ranking." desc="Ranking akan muncul selepas pelajar menghantar pentaksiran akhir." />
        </div>
      ) : ranked.length === 0 ? (
        <div className="mt-6">
          <EmptyState icon="🔎" title="Tiada ranking untuk tapisan ini." desc="Cuba pilih tingkatan atau kelas lain." />
        </div>
      ) : (
        <div className="card-pop mt-6 overflow-hidden !p-0">
          <div className="overflow-x-auto">
            <table className="w-full text-sm">
              <thead className="bg-forest text-white">
                <tr>
                  <th className="px-4 py-3 text-center font-bold">Rank</th>
                  <th className="px-4 py-3 text-left font-bold">Nama</th>
                  <th className="px-4 py-3 text-left font-bold">Kelas</th>
                  <th className="px-4 py-3 text-left font-bold">Kursus</th>
                  <th className="px-4 py-3 text-center font-bold">Markah</th>
                  <th className="px-4 py-3 text-center font-bold">%</th>
                  <th className="px-4 py-3 text-center font-bold">Masa</th>
                  <th className="px-4 py-3 text-center font-bold">Tarikh</th>
                </tr>
              </thead>
              <tbody className="divide-y divide-slate-100">
                {ranked.map((r) => (
                  <tr key={`${r.course_id ?? "course"}-${r.student_id}-${r.rank}`} className={cn("even:bg-slate-50/70", r.rank <= 3 && "font-semibold")}>
                    <td className="px-4 py-3 text-center">
                      {r.rank <= 3 ? ["🥇", "🥈", "🥉"][r.rank - 1] : `#${r.rank}`}
                    </td>
                    <td className="px-4 py-3 text-slate-800">{r.full_name ?? "—"}</td>
                    <td className="px-4 py-3 text-slate-500">{r.class_name ?? "—"}</td>
                    <td className="px-4 py-3 text-xs text-slate-500">{r.course_title ?? "—"}</td>
                    <td className="px-4 py-3 text-center text-forest">{r.score}/{r.total}</td>
                    <td className="px-4 py-3 text-center">{r.percentage}%</td>
                    <td className="px-4 py-3 text-center font-mono text-xs">{formatDuration(r.duration_seconds)}</td>
                    <td className="px-4 py-3 text-center text-xs text-slate-400">{formatDateTimeMY(r.submitted_at)}</td>
                  </tr>
                ))}
              </tbody>
            </table>
          </div>
        </div>
      )}
    </AdminShell>
  );
}
