import { Link } from "react-router-dom";
import { PUBLIC_COURSES } from "@/content/publicCourses";
import { totalSubQuestions } from "@/lib/quizAnswer";

const STEPS = [
  {
    n: "01",
    title: "Log Masuk",
    desc: "Guna akaun Google anda. Kali pertama, pilih nama penuh dan kelas Tingkatan 1 atau 2.",
    icon: "🔑",
    tone: "from-forest/15 to-mint/15 text-forest",
  },
  {
    n: "02",
    title: "Belajar Modul",
    desc: "Ikuti slaid interaktif mengikut kursus kelas anda, dari dalil hingga penghayatan.",
    icon: "📖",
    tone: "from-sky/15 to-forest/10 text-sky-dark",
  },
  {
    n: "03",
    title: "Kuiz Modul",
    desc: "Uji kefahaman dengan pelbagai bentuk soalan. Lulus untuk membuka modul seterusnya.",
    icon: "🧠",
    tone: "from-grape/15 to-sky/10 text-grape",
  },
  {
    n: "04",
    title: "Pentaksiran & Sijil",
    desc: "Jawab pentaksiran akhir sekali sahaja. Sijil dikeluarkan selepas semakan guru jika perlu.",
    icon: "🏆",
    tone: "from-sun/20 to-coral/10 text-sun-dark",
  },
];

const COURSE_TONES = [
  {
    card: "from-forest via-forest-light to-mint-dark",
    chip: "bg-white/15 text-white",
    accent: "text-mint",
  },
  {
    card: "from-grape via-grape-dark to-sky-dark",
    chip: "bg-white/15 text-white",
    accent: "text-sun",
  },
  {
    card: "from-sand-dark via-forest to-sky-dark",
    chip: "bg-white/15 text-white",
    accent: "text-sun-light",
  },
];

export default function HomePage() {
  const totalModules = PUBLIC_COURSES.reduce(
    (sum, course) => sum + course.modules.length,
    0,
  );
  const totalQuizItems = PUBLIC_COURSES.reduce(
    (sum, course) =>
      sum +
      course.modules.reduce(
        (moduleSum, module) => moduleSum + totalSubQuestions(module.quiz.questions),
        0,
      ),
    0,
  );
  const totalFinalItems = PUBLIC_COURSES.reduce(
    (sum, course) => sum + totalSubQuestions(course.finalQuiz.questions),
    0,
  );

  return (
    <div className="flex min-h-screen flex-col">
      <header className="relative overflow-hidden bg-gradient-to-br from-forest via-forest-light to-sky-dark text-white">
        <div aria-hidden className="pointer-events-none absolute -right-24 -top-24 h-96 w-96 rounded-full bg-white/10" />
        <div aria-hidden className="pointer-events-none absolute -bottom-32 -left-16 h-80 w-80 rounded-full bg-grape/25" />
        <span aria-hidden className="animate-floaty pointer-events-none absolute right-16 top-20 hidden text-5xl lg:block">
          ✨
        </span>
        <span aria-hidden className="animate-floaty pointer-events-none absolute bottom-24 right-40 hidden text-4xl lg:block">
          🕌
        </span>
        <div className="mx-auto w-full max-w-6xl px-6 py-16 md:py-24">
          <span className="inline-flex items-center gap-2 rounded-full bg-white/15 px-4 py-1.5 text-[11px] font-bold tracking-[0.28em] backdrop-blur-sm">
            📚 PENDIDIKAN ISLAM • KSSM
          </span>
          <h1 className="font-display mt-5 max-w-3xl text-4xl font-extrabold leading-tight md:text-6xl">
            SPOC Pendidikan Islam
          </h1>
          <p className="font-display mt-4 text-2xl font-bold text-mint md:text-3xl">
            Tiga kursus, satu portal pembelajaran 🌟
          </p>
          <p className="mt-5 max-w-2xl text-sm leading-7 text-white/80">
            Pelajar Tingkatan 1 memulakan <b>Islam Agama Fitrah</b>, kemudian boleh memilih
            <b> Solat Mercu Kejayaan</b>. Pelajar Tingkatan 2 mengikuti <b>Ketaatan Malaikat</b>.
            Belajar melalui slaid interaktif, kuiz pelbagai bentuk dan pentaksiran akhir,
            kemudian raih sijil pencapaian anda.
          </p>
          <div className="mt-8 flex flex-wrap gap-3">
            <Link
              to="/login"
              className="transition-soft rounded-full bg-white px-8 py-3 text-sm font-bold tracking-wide text-forest shadow-lg hover:-translate-y-0.5"
            >
              🚀 LOG MASUK
            </Link>
            <Link
              to="/sahkan-sijil"
              className="transition-soft rounded-full border-2 border-white/40 px-8 py-3 text-sm font-bold tracking-wide text-white hover:bg-white/10"
            >
              ✅ SAHKAN SIJIL
            </Link>
          </div>
        </div>
      </header>

      <main className="mx-auto w-full max-w-6xl px-6 py-14">
        <span className="inline-flex items-center rounded-full bg-forest/10 px-3 py-1 text-[11px] font-bold tracking-[0.22em] text-forest">
          KURSUS TERSEDIA
        </span>
        <h2 className="font-display mt-3 text-3xl font-extrabold text-slate-900">
          Pilih kursus mengikut tingkatan anda 🎓
        </h2>
        <p className="mt-2 max-w-2xl text-sm leading-6 text-slate-500">
          Semasa melengkapkan profil, pilih kelas yang betul. Sistem akan membuka kursus
          pertama yang sepadan secara automatik. Untuk Tingkatan 1, kursus Solat Mercu
          Kejayaan akan muncul sebagai pilihan selepas Islam Agama Fitrah selesai.
        </p>

        <div className="mt-8 grid gap-6 md:grid-cols-2 lg:grid-cols-3">
          {PUBLIC_COURSES.map((course, index) => {
            const tone = COURSE_TONES[index % COURSE_TONES.length];
            const quizItems = course.modules.reduce(
              (sum, module) => sum + totalSubQuestions(module.quiz.questions),
              0,
            );
            const finalItems = totalSubQuestions(course.finalQuiz.questions);
            return (
              <article
                key={course.course.id}
                className={`card-pop card-hover relative animate-fade-up overflow-hidden bg-gradient-to-br p-7 text-white ${tone.card}`}
              >
                <span
                  aria-hidden
                  className="pointer-events-none absolute -right-10 -top-12 h-44 w-44 rounded-full bg-white/10"
                />
                <span
                  aria-hidden
                  className="pointer-events-none absolute -bottom-16 right-16 h-32 w-32 rounded-full bg-white/10"
                />
                <div className="relative">
                  <span className={`inline-flex items-center rounded-full px-3 py-1 text-[10px] font-extrabold uppercase tracking-[0.2em] ${tone.chip}`}>
                    {course.course.subtitle}
                  </span>
                  <h3 className={`font-display mt-4 text-3xl font-extrabold leading-tight ${tone.accent}`}>
                    {course.course.title}
                  </h3>
                  <p className="mt-3 text-sm leading-6 text-white/80">
                    {course.course.description}
                  </p>
                  <div className="mt-5 flex flex-wrap gap-2 text-[11px] font-bold">
                    <span className="rounded-full bg-white/15 px-3 py-1.5">
                      📚 {course.modules.length} modul
                    </span>
                    <span className="rounded-full bg-white/15 px-3 py-1.5">
                      🧠 {quizItems} item kuiz
                    </span>
                    <span className="rounded-full bg-white/15 px-3 py-1.5">
                      📝 {finalItems} item akhir
                    </span>
                  </div>
                  <Link
                    to="/login"
                    className="transition-soft mt-6 inline-flex items-center rounded-full bg-white px-6 py-2.5 text-sm font-bold text-slate-800 shadow-lg hover:-translate-y-0.5"
                  >
                    Masuk ke kursus →
                  </Link>
                </div>
              </article>
            );
          })}
        </div>

        <span className="mt-12 inline-flex items-center rounded-full bg-forest/10 px-3 py-1 text-[11px] font-bold tracking-[0.22em] text-forest">
          CARA IA BERFUNGSI
        </span>
        <h2 className="font-display mt-3 text-3xl font-extrabold text-slate-900">Empat langkah mudah 🎯</h2>
        <ol className="mt-8 grid gap-5 md:grid-cols-4">
          {STEPS.map((s) => (
            <li key={s.n} className={`card-pop card-hover animate-fade-up bg-gradient-to-br p-6 ${s.tone}`}>
              <div className="flex items-start justify-between">
                <p className="font-display text-4xl font-extrabold opacity-30">{s.n}</p>
                <span aria-hidden className="flex h-11 w-11 items-center justify-center rounded-2xl bg-white text-xl shadow-sm">
                  {s.icon}
                </span>
              </div>
              <p className="font-display mt-4 text-lg font-extrabold text-slate-800">{s.title}</p>
              <p className="mt-1 text-sm leading-6 text-slate-500">{s.desc}</p>
            </li>
          ))}
        </ol>

        <div className="card-pop mt-10 flex flex-wrap items-center justify-between gap-4 bg-gradient-to-r from-sun-light via-white to-coral-light p-6 text-sm leading-6 text-slate-600">
          <p className="max-w-2xl">
            Portal ini mengandungi <b>{PUBLIC_COURSES.length} kursus</b>, <b>{totalModules} modul</b>,{" "}
            <b>{totalQuizItems} item kuiz</b> dan <b>{totalFinalItems} item pentaksiran akhir</b>.
            Sijil dikeluarkan selepas pentaksiran akhir selesai dan semakan guru (jika ada soalan subjektif).
          </p>
          <span aria-hidden className="animate-floaty text-4xl">
            🎓
          </span>
        </div>
      </main>

      <footer className="mt-auto border-t border-slate-200/70 px-6 py-6 text-center text-xs font-medium text-slate-400">
        SPOC Pendidikan Islam • Tingkatan 1 &amp; 2 • Islam Agama Fitrah, Solat Mercu Kejayaan &amp; Ketaatan Malaikat
      </footer>
    </div>
  );
}
