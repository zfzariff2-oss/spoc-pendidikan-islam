# SPOC Pendidikan Islam

Platform SPOC statik untuk **Pendidikan Islam Tingkatan 1 & 2**.
Dibina dengan **Vite + React + TypeScript + Tailwind CSS**, menggunakan **Supabase**
untuk auth/database dan **Google Sheets** untuk laporan.

- **Tiga kursus dalam satu portal**:
  - **Islam Agama Fitrah** (Tingkatan 1) — 4 modul, 20 item kuiz, 20 item pentaksiran akhir.
  - **Solat Mercu Kejayaan** (Tingkatan 1) — 7 modul, 35 item kuiz, 20 item pentaksiran akhir.
  - **Ketaatan Malaikat** (Tingkatan 2) — 4 modul, 20 item kuiz (isi tempat kosong, padanan, betul/salah, MCQ), 20 item pentaksiran akhir auto-markah.
- **Kelas menentukan kursus pertama**: `1 ...` → Islam Agama Fitrah dahulu, kemudian Solat Mercu Kejayaan; `2 ...` → Ketaatan Malaikat.
- **Kursus T1 berurutan tetapi pilihan**: selepas Islam Agama Fitrah selesai, Solat Mercu Kejayaan muncul sebagai pilihan. Pelajar boleh memilih untuk memulakannya atau kekal di kursus pertama.
- **Modul berurutan** — modul seterusnya hanya terbuka selepas nota dan kuiz modul sebelumnya selesai.
- **Satu percubaan** pentaksiran akhir.
- **Ranking** top 20 + kedudukan sendiri, dikira mengikut kursus.
- **Sijil** selepas pentaksiran akhir; templat T1 dan T2 berasingan.
- **Google Sheets sync** setiap kali hantar + butang sync semua.
- **TTS Bahasa Melayu** untuk tajuk slaid, kad dan soalan; singkatan `SAW` / `SWT` / `RA` disebut penuh.
- **Kad visual T2** menggunakan imej 2:3 (1024 × 1536) yang responsif tanpa potongan teks.
- **Kelas pelajar** daripada senarai tetap 11 kelas T1 dan 11 kelas T2.
- Admin: pelajar, keputusan, semakan subjektif (masa depan), ranking, sijil, Guru Kelas, tetapan Sheet.
- **Guru Kelas**: satu atau lebih kelas, hanya melihat pelajar dan data kelas yang ditetapkan.

## URL

- GitHub Pages: `https://zfzariff2-oss.github.io/spoc-pendidikan-islam/`
- Supabase: `https://ghrzskkcxkezczxlnugr.supabase.co`
- Google Sheet: `1XNTSigIP-OdgvaSczIlLaFpAJUtq3gXle5OqGtgUWL4`

## 1. Jalankan secara lokal

```bash
npm install
npm run dev
```

Buka `http://localhost:5173`.

Build production:

```bash
npm run build
npm run preview
```

## 2. Supabase (WAJIB)

Buka **Supabase SQL Editor**:
`https://supabase.com/dashboard/project/ghrzskkcxkezczxlnugr/sql/new`

Jalankan sama ada:

- **`supabase/setup.sql`** (semua sekali gus — disyorkan untuk pemasangan baharu), atau
- fail mengikut urutan:
  1. `supabase/migrations/001_schema.sql`
  2. `supabase/migrations/002_rpc.sql`
  3. `supabase/migrations/004_teachers_and_classes.sql`
  4. `supabase/migrations/005_sequential_unlock.sql`
  5. `supabase/migrations/006_multi_course_and_grading.sql`
  6. `supabase/migrations/003_seed.sql` (seed T1 — Solat)
  7. `supabase/migrations/007_t2_seed.sql` (seed T2)
  8. `supabase/migrations/008_admin_final_analysis.sql` (analisis pentaksiran)
  9. `supabase/migrations/009_course_sequence_gate.sql` (urutan & pemilih kursus T1)
  10. `supabase/migrations/010_islam_agama_fitrah_seed.sql` (seed Islam Agama Fitrah)

Bagi pangkalan data sedia ada yang sudah mempunyai T1:
- jalankan **`006_multi_course_and_grading.sql`** untuk multi-kursus, kelas T2,
  jenis soalan baharu dan sijil SPOC;
- jalankan **`007_t2_seed.sql`** untuk memasukkan kursus Ketaatan Malaikat;
- jalankan **`008_admin_final_analysis.sql`** untuk analisis jawapan, Indeks
  Kesukaran dan Indeks Diskriminasi pada halaman **Keputusan**;
- jalankan **`009_course_sequence_gate.sql`** untuk menjadikan Islam Agama Fitrah
  sebagai kursus pertama T1 dan membuka pemilih kursus;
- jalankan **`010_islam_agama_fitrah_seed.sql`** untuk memasukkan kandungan
  kursus Islam Agama Fitrah. **Jalankan 009 dahulu, kemudian 010.**
- atau jalankan satu fail gabungan: **`supabase/apply_islam_agama_fitrah.sql`**.

`003_seed.sql`, `007_t2_seed.sql` dan `010_islam_agama_fitrah_seed.sql` dijana daripada kandungan frontend. Jika kandungan berubah:

```bash
npm run generate:keys
```

Kemudian jalankan semula seed kursus yang berkenaan. **Jangan** jalankan semula
seed semasa pelajar sedang menjawab.

Audio TTS Bahasa Melayu dijana sebagai fail MP3 statik untuk **tajuk slaid**,
**setiap kad** (naratif penuh) dan **soalan**:

```bash
# Google Cloud TTS (perlu API key)
GOOGLE_TTS_API_KEY="..." npm run generate:tts

# Edge TTS (percuma, tanpa API key)
python -m pip install --user edge-tts
npm run generate:tts:edge
```

Di Windows PowerShell:

```powershell
$env:GOOGLE_TTS_API_KEY="..."; npm run generate:tts
```

Guna `-- --force` untuk jana semula semua fail. Key Google hanya digunakan
semasa penjanaan dan **tidak** disimpan dalam repo/frontend. Jika key pernah
dikongsi, hadkan penggunaannya pada Google Cloud Console dan tukar key baharu.
Edge TTS menggunakan suara `ms-MY-YasminNeural` sahaja; Google TTS menggunakan
`ms-MY-Wavenet-A` untuk Solat Mercu Kejayaan. Islam Agama Fitrah dan Ketaatan
Malaikat menggunakan suara berselang-seli `ms-MY-Wavenet-A/B/C/D` mengikut
modul (perempuan/lelaki/perempuan/lelaki). Jana kursus tertentu sahaja dengan:

```bash
GOOGLE_TTS_API_KEY="..." node scripts/generate-google-tts.mjs --course=iaf
```

Fail audio disimpan di:

- `public/audio/tts/titles/<slide-id>.mp3`
- `public/audio/tts/cards/<slide-id>-<index>.mp3`
- `public/audio/tts/questions/<question-id>.mp3`

Jika fail audio tiada, frontend menggunakan Web Speech API sebagai fallback.

### Auth Google (GIS)

1. Buka [Google Cloud Console](https://console.cloud.google.com/apis/credentials):
   - **Authorized JavaScript origins:**
     - `http://localhost:5173`
     - `https://zfzariff2-oss.github.io`
   - **Authorized redirect URIs:**
     - `https://ghrzskkcxkezczxlnugr.supabase.co/auth/v1/callback`
2. Di Supabase Dashboard → **Authentication → Providers → Google**:
   - Enable.
   - Masukkan **Client ID** dan **Client Secret**.
3. Di Supabase → **Authentication → URL Configuration**:
   - Site URL: `https://zfzariff2-oss.github.io/spoc-pendidikan-islam`
   - Redirect URLs:
     - `http://localhost:5173/**`
     - `https://zfzariff2-oss.github.io/spoc-pendidikan-islam/**`

Admin: emel **`zfzariff2@gmail.com`** akan diberi peranan `ADMIN` secara automatik oleh trigger.
Emel lain akan menjadi `STUDENT` dan perlu mengisi nama penuh + kelas.

### Guru Kelas

1. Log masuk sebagai admin → **Guru Kelas**.
2. Masukkan emel Google guru dan tandakan satu atau lebih kelas (11 kelas T1 + 11 kelas T2):
   `1 AMANAH`, `1 BUDIMAN`, `1 CEKAL`, `1 DAMAI`, `1 EHSAN`, `1 FIKRAH`,
   `1 GIGIH`, `1 JUJUR`, `1 IKHLAS`, `1 KUKUH`, `1 MURNI`,
   `2 AMANAH`, `2 BUDIMAN`, `2 CEKAL`, `2 DAMAI`, `2 EHSAN`, `2 FIKRAH`,
   `2 GIGIH`, `2 JUJUR`, `2 IKHLAS`, `2 KUKUH`, `2 MURNI`.
3. Jika guru belum pernah log masuk, status menunjukkan **Menunggu Log Masuk**.
   Apabila guru log masuk dengan emel tersebut, akaunnya automatik menjadi
   `TEACHER` (label **Guru Kelas**).
4. Guru hanya nampak dashboard, pelajar, keputusan, ranking dan sijil bagi kelas
   yang ditetapkan. Halaman **Guru Kelas** dan **Tetapan Sheet** hanya untuk admin.
5. Untuk membuang akses, tekan **Buang** dalam senarai Guru Kelas. Akaun guru
   kembali menjadi pelajar dan perlu melengkapkan profil semula jika digunakan
   sebagai pelajar.

Penapisan kelas dibuat di pelayan melalui RPC Supabase (`staff_class_scope()`),
bukan sekadar disembunyikan di frontend.

### Senarai kelas pelajar

Pelajar memilih kelas daripada dropdown semasa melengkapkan profil. Senarai
kelas diselaraskan antara frontend (`src/lib/classes.ts`) dan pengesahan SQL
(`public.is_valid_class()`). Jika senarai kelas berubah, kemas kini kedua-dua
tempat dan jalankan semula `004_teachers_and_classes.sql`.

## 3. Google Sheets (Apps Script)

1. Buka Google Sheet:
   `https://docs.google.com/spreadsheets/d/1XNTSigIP-OdgvaSczIlLaFpAJUtq3gXle5OqGtgUWL4`
2. **Extensions → Apps Script**.
3. Tampal kandungan `integrations/google-sheets/Code.gs` ke `Code.gs`.
4. Jalankan fungsi **`setup`** sekali. Lihat **Execution log** untuk `WEBHOOK_SECRET`.
5. **Deploy → New deployment → Web app**:
   - Execute as: **Me**
   - Who has access: **Anyone**
6. Salin URL `/exec`.
7. Di panel admin MOOC → **Tetapan Sheet**:
   - Masukkan URL webhook.
   - Masukkan secret.
   - Tekan **Simpan Tetapan**.
   - Tekan **Sync Semua ke Sheet**.

Tab yang akan dicipta:

- `Pelajar` — snapshot pelajar
- `Keputusan` — setiap percubaan kuiz/pentaksiran
- `Sijil` — setiap sijil
- `Ranking` — ranking penuh

## 4. Deploy GitHub Pages

Repo: `spoc-pendidikan-islam` (public, project site).

```bash
git init
git add .
git commit -m "SPOC Pendidikan Islam — portal T1 & T2"
git branch -M main
git remote add origin https://github.com/zfzariff2-oss/spoc-pendidikan-islam.git
git push -u origin main
```

GitHub Actions (`.github/workflows/deploy.yml`) akan build dan deploy ke
`https://zfzariff2-oss.github.io/spoc-pendidikan-islam/`.

Jika perlu, di GitHub → **Settings → Pages** pilih source **GitHub Actions**.

## 5. Struktur

```text
src/
  content/course.ts          # Solat: 7 modul, 35 soalan kuiz, 20 soalan akhir
  content/islamAgamaFitrahCourse.ts # Islam Agama Fitrah: 4 modul, 20 item kuiz, 20 item akhir
  context/AuthContext.tsx    # sesi GIS + profil + kelas guru
  components/                # UI, slaid, kuiz, pentaksiran, sijil
  pages/                     # halaman pelajar + admin + Guru Kelas
  lib/                       # Supabase, PDF sijil, TTS, kelas, utiliti
supabase/migrations/         # skema, RPC, seed, guru & kelas (004), kunci modul (005),
                             # multi-kursus (006), analisis (008), urutan kursus (009)
integrations/google-sheets/  # Apps Script webhook
public/audio/tts/            # MP3 tajuk, kad dan soalan
```

## 6. Peraturan pentaksiran

- **Kursus T1 berurutan**: Islam Agama Fitrah mesti selesai dahulu. Selepas sijilnya dikeluarkan, Solat Mercu Kejayaan muncul sebagai pilihan di dashboard.
- Pelajar boleh memilih untuk memulakan Solat Mercu Kejayaan atau kekal di kursus pertama. Mereka juga boleh bertukar semula antara kursus yang tersedia.
- Modul dibuka secara berurutan: modul seterusnya hanya terbuka selepas **semua nota** dan **kuiz modul sebelumnya lulus**.
- Kuiz modul dikunci sehingga semua nota/slaid modul itu selesai.
- Jika kuiz gagal, pelajar perlu mengulang kuiz; modul seterusnya kekal terkunci sehingga lulus.
- Kuiz modul: 5 soalan, lulus 80%, percubaan tanpa had.
- Pentaksiran akhir: 20 soalan, **satu percubaan sahaja**.
- Masa bermula apabila pelajar tekan **Mula Pentaksiran**.
- Jika refresh/tutup browser, percubaan yang sama boleh disambung; masa terus berjalan.
- Tiada had masa.
- Ranking: markah betul DESC → masa ASC → tarikh hantar ASC.
- Sijil: dijana selepas hantar, tanpa mengira markah.
- Nama pada sijil dipaparkan **HURUF BESAR**, bersama kelas dan tarikh selesai.

## 7. Keselamatan

- `VITE_SUPABASE_PUBLISHABLE_KEY` memang selamat untuk frontend **selagi RLS diaktifkan**.
- **Jangan** letak `service_role` key dalam frontend.
- Jawapan betul hanya dalam `question_keys`; pelajar tidak boleh membaca jadual itu.
- Pemarkahan dibuat dalam RPC `security definer`.
- Data Guru Kelas ditapis di pelayan mengikut `staff_class_scope()`; guru tidak
  boleh mengakses kelas lain melalui RPC atau URL.
- Halaman **Guru Kelas** dan **Tetapan Sheet** hanya boleh diakses `ADMIN`.
- Apps Script webhook dilindungi `WEBHOOK_SECRET`.
- Client Secret Google hanya dalam dashboard Supabase, bukan dalam repo.
- Jangan commit token GitHub. Revoke token yang pernah dikongsi.

## 8. Nota

- Panel admin **tidak** menyunting kandungan. Kandungan diurus melalui
  `src/content/course.ts` + `npm run generate:keys`.
- Jika mahu tambah/edit soalan, ubah fail kandungan, jana semula seed, dan jalankan
  `003_seed.sql` semula.
- **Aliran audio kad:**
  - Pelajar tekan kad pertama (**Mula Dengar**).
  - Audio **tajuk slaid** dimainkan dahulu, kemudian audio kad 1, 2, 3… secara auto-sambung.
  - Setiap audio kad menyebut **label kad** (contoh: “Maksud”, “Syarat wajib”, “Perkara 1”) sebelum kandungannya.
  - Singkatan **SAW**, **SWT** dan **RA** disebut penuh dalam audio: “Sallallahu alaihi wasallam”, “Subhanahu wa ta'ala” dan “Radiyallahu anhu”.
  - Setiap kad ditanda **✓ Selesai** selepas audionya tamat.
  - Butang **⏸ Hentikan** menghentikan audio; kad yang belum selesai menunjukkan **Sambung Dengar**.
  - Selepas semua kad selesai, butang **🔊 Dengar** satu-satu muncul dan butang **Seterusnya** dibuka.
  - Jika pelajar keluar slaid di tengah, slaid perlu dimulakan semula dari kad pertama.
- **TTS** menggunakan audio MP3 Google Cloud TTS yang dijana melalui
  `scripts/generate-google-tts.mjs` dan disimpan di `public/audio/tts/{titles,cards,questions}`.
  Key hanya digunakan semasa penjanaan; ia tidak dimasukkan ke frontend. Jika fail
  audio tiada, frontend fallback ke Web Speech API dengan normalisasi singkatan yang sama.
- **Peranan Guru Kelas** menggunakan `profiles.role = 'TEACHER'` dan jadual
  `teacher_assignments(email, class_name)`. Satu guru boleh memegang lebih daripada
  satu kelas. Skop kelas dikuatkuasakan dalam RPC Supabase, jadi guru tidak boleh
  membaca kelas lain walaupun menukar URL.
- Kesan bunyi (klik/betul/salah/ralat) menggunakan Web Audio API; tiada fail
  audio luaran diperlukan untuk kesan bunyi.
