# Setup Kursus Ketaatan Malaikat (Tingkatan 2)

Panduan ini menyambung kursus T2 ke portal sedia ada. Kursus T1 **tidak**
terjejas: semua data lama diisi `course_id = 'solat-mercu-kejayaan'`.

## 1. Jalankan migrasi Supabase

Buka **Supabase → SQL Editor**, kemudian jalankan mengikut urutan:

1. `supabase/migrations/006_multi_course_and_grading.sql`
2. `supabase/migrations/007_t2_seed.sql`
3. `supabase/migrations/008_admin_final_analysis.sql`

> Jangan jalankan `003_seed.sql` pada pangkalan data live yang sudah ada T1
> kecuali anda mahu set semula metadata T1. Untuk pemasangan baharu, gunakan
> `supabase/setup.sql` yang telah disusun semula.

### Semakan selepas migrasi

```sql
select id, title, class_prefix from public.courses order by class_prefix;
-- Dijangka: solat-mercu-kejayaan (1), ketaatan-malaikat (2)

select course_id, count(*) as modul
from public.course_lessons
group by course_id;
-- Dijangka: T1 = 7, T2 = 4

select course_id, kind, count(*) as kuiz
from public.course_quizzes
group by course_id, kind
order by course_id, kind;
-- Dijangka: T1 = 7 MODULE + 1 FINAL, T2 = 4 MODULE + 1 FINAL
```

Jika `007_t2_seed.sql` berjaya, `course_lessons` akan mempunyai
`t2-modul-1` … `t2-modul-4`, dan `course_quizzes` akan mempunyai
`t2-kuiz-modul-1` … `t2-kuiz-modul-4` serta `t2-pentaksiran-akhir`.

## 2. Masukkan imej

Folder: `public/images/courses/ketaatan-malaikat/`

- `README.md` — senarai 24 fail + teks setiap kad.
- `PROMPTS.md` — 24 prompt final untuk ChatGPT.

Imej mesti **1024 × 1536 px (2:3)**, WebP, teks dalam margin 80 px. Aplikasi
memaparkan imej dengan `width: 100%; height: auto` — tiada potongan.

Untuk kad dalil, gunakan plak PNG siap dalam
`public/ayat/ketaatan-malaikat/` (5 fail PNG + 5 fail teks). Jangan taip ayat
Arab dalam ChatGPT.

## 3. Pratonton sebelum deploy

```bash
npm run dev
```

- `http://localhost:5173/pratonton/ketaatan-malaikat` — 24 slot imej.
- `http://localhost:5173/pratonton/soalan-t2` — paparan 4 format soalan objektif.

Selepas deploy, URL yang sama berada di bawah
`https://zfzariff2-oss.github.io/spoc-pendidikan-islam/`.

## 4. Uji aliran pelajar T2

1. Daftar/log masuk dengan akaun pelajar.
2. Lengkapkan profil dan pilih kelas **2 AMANAH** (atau mana-mana kelas 2).
3. Dashboard patut memaparkan **4 modul** T2, bukan 7 modul T1.
4. Modul 1 — isi tempat kosong (auto-markah).
5. Modul 2 — padanan (auto-markah, 1 markah setiap pasangan).
6. Modul 3 — betul/salah (auto-markah).
7. Modul 4 — 5 soalan objektif A–D (auto-markah).
8. Pentaksiran akhir — 20 item: 9 objektif A–D, 4 betul/salah, 4 padanan
   dan 3 isi tempat kosong. Semua auto-markah. Sijil dikeluarkan serta-merta
   selepas pentaksiran dihantar, tanpa menunggu guru.

## 5. Semakan guru

- T2 menggunakan soalan objektif sepenuhnya, jadi **tiada jawapan menunggu
  semakan guru**.
- Halaman `/admin/semakan` dikekalkan untuk kursus yang menggunakan soalan
  subjektif pada masa hadapan.
- Guru masih boleh memantau pelajar T2 melalui **Dashboard, Pelajar,
  Keputusan, Ranking dan Sijil**.
- Pastikan guru diberi kelas T2 melalui **Admin → Guru Kelas** (contoh:
  `2 AMANAH`) untuk pemantauan.

## 6. Nota penting

- **Jangan jalankan semula `007_t2_seed.sql` semasa pelajar sedang menjawab.**
  Skrip itu memadam dan memasukkan semula `question_keys` T2. Percubaan yang
  sudah selesai tidak dipadam, tetapi elakkan gangguan semasa kuiz berjalan.
- T2 menggunakan soalan objektif/auto-markah sepenuhnya. Sijil dikeluarkan
  serta-merta selepas pentaksiran akhir dihantar.
- Kursus ditentukan oleh awalan kelas:
  - `1 ...` → Solat Mercu Kejayaan
  - `2 ...` → Ketaatan Malaikat
- Jika pelajar menukar kelas dari T1 ke T2, kemajuan T1 kekal dalam pangkalan
  data tetapi dashboard akan memaparkan kursus T2 sahaja.
- Semua fungsi lama T1 masih menggunakan `course_id = 'solat-mercu-kejayaan'`
  secara lalai, jadi aliran T1 tidak berubah.
