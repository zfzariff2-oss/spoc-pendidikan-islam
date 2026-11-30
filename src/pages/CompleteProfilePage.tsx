import { useState } from "react";
import { useNavigate } from "react-router-dom";
import { useAuth } from "@/context/AuthContext";
import {
  classCoursePrefix,
  classesForForm,
  isClassOption,
  normalizeClassName,
  type FormLevel,
} from "@/lib/classes";
import { ConfirmDialog } from "@/components/Modal";
import { Alert, Field, PrimaryButton, SelectInput, TextInput } from "@/components/ui";

export default function CompleteProfilePage() {
  const navigate = useNavigate();
  const { profile, completeProfile } = useAuth();
  const [name, setName] = useState(profile?.full_name ?? "");
  const [form, setForm] = useState<FormLevel | "">(
    (classCoursePrefix(profile?.class_name) ?? "") as FormLevel | "",
  );
  const [className, setClassName] = useState(
    isClassOption(profile?.class_name) ? normalizeClassName(profile?.class_name) : "",
  );
  const [error, setError] = useState<string | null>(null);
  const [confirmOpen, setConfirmOpen] = useState(false);
  const [saving, setSaving] = useState(false);

  const classOptions = classesForForm(form);

  function changeForm(value: FormLevel | "") {
    setForm(value);
    setError(null);
    if (!value || classCoursePrefix(className) !== value) {
      setClassName("");
    }
  }

  function submit(e: React.FormEvent<HTMLFormElement>) {
    e.preventDefault();
    setError(null);

    const trimmedName = name.trim();
    if (trimmedName.length < 3) {
      setError("Masukkan nama penuh sekurang-kurangnya 3 aksara.");
      return;
    }
    if (!form) {
      setError("Pilih tingkatan anda terlebih dahulu.");
      return;
    }
    if (!className || !isClassOption(className) || classCoursePrefix(className) !== form) {
      setError("Pilih kelas yang sepadan dengan tingkatan anda.");
      return;
    }

    setConfirmOpen(true);
  }

  async function confirmSave() {
    setSaving(true);
    setError(null);
    try {
      const next = await completeProfile(name.trim(), className);
      setConfirmOpen(false);
      if (next.role === "ADMIN" || next.role === "TEACHER") {
        navigate("/admin", { replace: true });
      } else {
        navigate("/dashboard", { replace: true });
      }
    } catch (err) {
      setConfirmOpen(false);
      setError(err instanceof Error ? err.message : "Gagal menyimpan profil.");
    } finally {
      setSaving(false);
    }
  }

  return (
    <div className="relative min-h-screen overflow-hidden bg-gradient-to-br from-forest via-forest-light to-sky-dark px-4 py-10 md:px-8 md:py-16">
      <div aria-hidden className="pointer-events-none absolute -right-24 -top-24 h-96 w-96 rounded-full bg-white/10" />
      <div aria-hidden className="animate-floaty pointer-events-none absolute -bottom-32 -left-16 h-80 w-80 rounded-full bg-grape/25" />

      <div className="relative mx-auto grid w-full max-w-4xl items-center gap-8 md:grid-cols-2">
        <div className="text-white">
          <span className="inline-flex w-fit items-center gap-2 rounded-full bg-white/15 px-4 py-1.5 text-[11px] font-bold tracking-[0.25em] backdrop-blur-sm">
            🎓 LANGKAH TERAKHIR
          </span>
          <h1 className="font-display mt-5 text-4xl font-extrabold leading-tight md:text-5xl">
            Satu langkah lagi sebelum mula belajar.
          </h1>
          <p className="mt-5 max-w-md text-sm leading-7 text-white/80">
            Akaun Google anda telah disahkan. Kami hanya perlukan nama penuh dan kelas supaya kemajuan
            serta sijil anda direkodkan dengan betul.
          </p>
          <ul className="mt-7 grid gap-3 text-sm font-medium text-white/90">
            <li className="flex items-center gap-3">
              <span aria-hidden className="flex h-9 w-9 items-center justify-center rounded-xl bg-white/15">✍️</span>
              Nama penuh akan dicetak pada sijil
            </li>
            <li className="flex items-center gap-3">
              <span aria-hidden className="flex h-9 w-9 items-center justify-center rounded-xl bg-white/15">🏫</span>
              Kelas membantu guru memantau kemajuan
            </li>
            <li className="flex items-center gap-3">
              <span aria-hidden className="flex h-9 w-9 items-center justify-center rounded-xl bg-white/15">🔒</span>
              Tiada kata laluan tambahan diperlukan
            </li>
          </ul>
        </div>

        <div className="card-pop bg-white p-6 md:p-8">
          <h2 className="font-display text-2xl font-extrabold text-slate-900 md:text-3xl">Lengkapkan Profil</h2>
          <p className="mt-2 text-sm leading-6 text-slate-500">
            Isi maklumat di bawah dengan betul. Anda hanya perlu melakukannya sekali.
          </p>

          <form onSubmit={submit} className="mt-6 grid gap-5">
            <div className="rounded-2xl border border-forest/10 bg-forest/5 p-4">
              <p className="text-[11px] font-bold tracking-widest text-forest/70">AKAUN GOOGLE</p>
              <p className="mt-1 break-all text-sm font-semibold text-slate-700">
                {profile?.email ?? "Akaun Google disahkan"}
              </p>
            </div>

            <Field label="NAMA PENUH" htmlFor="name">
              <TextInput
                id="name"
                name="name"
                value={name}
                onChange={(event) => setName(event.target.value)}
                placeholder="cth. Ahmad bin Abdullah"
                autoComplete="name"
                required
                minLength={3}
                maxLength={100}
              />
            </Field>
            <p className="-mt-3 text-xs leading-5 text-slate-400">
              Masukkan nama penuh seperti dalam kad pelajar. Nama ini akan tercetak pada sijil dalam HURUF BESAR.
            </p>

            <div className="grid gap-4 sm:grid-cols-2">
              <Field label="TINGKATAN" htmlFor="formLevel">
                <SelectInput
                  id="formLevel"
                  name="formLevel"
                  value={form}
                  onChange={(event) => changeForm(event.target.value as FormLevel | "")}
                  required
                >
                  <option value="" disabled>
                    — Pilih tingkatan —
                  </option>
                  <option value="1">Tingkatan 1</option>
                  <option value="2">Tingkatan 2</option>
                </SelectInput>
              </Field>

              <Field label="KELAS" htmlFor="className">
                <SelectInput
                  id="className"
                  name="className"
                  value={className}
                  onChange={(event) => setClassName(event.target.value)}
                  disabled={!form}
                  required
                >
                  <option value="" disabled>
                    {form ? "— Pilih kelas anda —" : "Pilih tingkatan dahulu"}
                  </option>
                  {classOptions.map((option) => (
                    <option key={option} value={option}>
                      {option}
                    </option>
                  ))}
                </SelectInput>
              </Field>
            </div>
            <p className="-mt-3 text-xs leading-5 text-slate-400">
              Pilih tingkatan dahulu, kemudian kelas anda. Senarai kelas akan ditapis mengikut tingkatan supaya lebih mudah dipilih.
            </p>

            {error && <Alert>{error}</Alert>}

            <PrimaryButton type="submit" disabled={saving} className="w-full">
              {saving ? "Menyimpan…" : "SIMPAN & MULA BELAJAR"}
            </PrimaryButton>
          </form>
        </div>
      </div>

      <ConfirmDialog
        open={confirmOpen}
        onClose={() => setConfirmOpen(false)}
        onConfirm={confirmSave}
        pending={saving}
        title="Sahkan maklumat anda"
        description="Adakah anda pasti maklumat yang dimasukkan adalah benar dan tepat?"
        confirmLabel="Ya, sahkan"
        cancelLabel="Semak semula"
      >
        <div className="rounded-2xl border border-forest/15 bg-forest/5 p-4">
          <dl className="grid gap-3 text-sm">
            <div>
              <dt className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-forest/60">
                Nama penuh
              </dt>
              <dd className="mt-0.5 font-bold text-slate-800">{name.trim() || "—"}</dd>
            </div>
            <div>
              <dt className="text-[10px] font-extrabold uppercase tracking-[0.14em] text-forest/60">
                Tingkatan &amp; kelas
              </dt>
              <dd className="mt-0.5 font-bold text-slate-800">
                {form ? `Tingkatan ${form}` : "—"}
                {className ? ` • ${className}` : ""}
              </dd>
            </div>
          </dl>
        </div>
        <p className="mt-3 text-xs leading-5 text-slate-500">
          Nama dan kelas ini akan digunakan pada sijil serta rekod kemajuan anda. Pastikan ejaan nama
          betul sebelum meneruskan.
        </p>
      </ConfirmDialog>
    </div>
  );
}
