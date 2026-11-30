-- ============================================================================
-- SPOC Pendidikan Islam — APPLY SEKALI: Islam Agama Fitrah + kunci kursus T1
--
-- Cara guna (Supabase SQL Editor):
--   1. Buka SQL Editor projek Supabase.
--   2. Tampal SELURUH fail ini.
--   3. Tekan Run.
--
-- Fail ini menggabungkan:
--   - 009_course_sequence_gate.sql
--   - 010_islam_agama_fitrah_seed.sql
-- ============================================================================

-- ============================================================================
-- SPOC Pendidikan Islam — Urutan kursus & pemilih kursus
-- Jalankan selepas 008_admin_final_analysis.sql.
--
-- Perubahan utama:
--   1. courses.sort_order — urutan kursus dalam setiap tingkatan.
--   2. Kursus Islam Agama Fitrah (T1) menjadi kursus pertama.
--   3. Semua pelajar T1 sedia ada dipindahkan ke kursus baharu, kecuali
--      mereka yang sudah mempunyai sijil kursus tersebut.
--   4. RPC list_my_courses() — hanya kursus yang layak dipaparkan.
--   5. RPC select_course() — pilih/tukar kursus dengan semakan prasyarat.
--   6. RPC get_my_certificates() — semua sijil pelajar.
--
-- Nota: migrasi ini TIDAK memadam lesson_progress, quiz_attempts,
-- final_assessment_attempts atau certificates sedia ada.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Urutan kursus
-- ---------------------------------------------------------------------------
alter table public.courses
  add column if not exists sort_order int not null default 1;

-- Buang kekangan unik lama pada class_prefix (jika ada). Kekangan ini
-- menghalang dua kursus T1 daripada wujud serentak.
do $$
declare
  r record;
begin
  for r in
    select con.conname
    from pg_constraint con
    join pg_class rel on rel.oid = con.conrelid
    join pg_namespace n on n.oid = rel.relnamespace
    where n.nspname = 'public'
      and rel.relname = 'courses'
      and con.contype = 'u'
      and pg_get_constraintdef(con.oid) = 'UNIQUE (class_prefix)'
  loop
    execute format('alter table public.courses drop constraint %I', r.conname);
  end loop;
end $$;

alter table public.courses drop constraint if exists courses_class_prefix_key;

-- Kursus sedia ada: Solat ialah kursus kedua bagi T1; Ketaatan kekal pertama.
update public.courses
   set sort_order = 2
 where id = 'solat-mercu-kejayaan';

update public.courses
   set sort_order = 1
 where id = 'ketaatan-malaikat';

insert into public.courses (id, title, subtitle, description, class_prefix, sort_order)
values (
  'islam-agama-fitrah',
  'Islam Agama Fitrah',
  'Pendidikan Islam Tingkatan 1',
  'Kursus SPOC interaktif tentang Islam sebagai agama fitrah: maksud dan keperluan beragama, kesesuaian syariat dengan fitrah, kebenaran Islam, serta ciri-ciri agama fitrah.',
  '1',
  1
)
on conflict (id) do update set
  title = excluded.title,
  subtitle = excluded.subtitle,
  description = excluded.description,
  class_prefix = excluded.class_prefix,
  sort_order = excluded.sort_order;

alter table public.courses drop constraint if exists courses_class_prefix_sort_order_key;
alter table public.courses
  add constraint courses_class_prefix_sort_order_key unique (class_prefix, sort_order);

create index if not exists idx_courses_class_order
  on public.courses(class_prefix, sort_order);

-- ---------------------------------------------------------------------------
-- 2. Kelas memilih kursus pertama dalam urutannya
-- ---------------------------------------------------------------------------
create or replace function public.course_id_for_class(p_class text)
returns text
language sql
stable
security definer
set search_path = public
as $$
  select c.id
  from public.courses c
  where public.normalize_class_name(p_class) like c.class_prefix || ' %'
  order by c.sort_order asc
  limit 1;
$$;

revoke all on function public.course_id_for_class(text) from public;
grant execute on function public.course_id_for_class(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 3. Pindahkan pelajar T1 sedia ada ke kursus Islam Agama Fitrah
-- ---------------------------------------------------------------------------
update public.profiles p
   set course_id = 'islam-agama-fitrah',
       updated_at = now()
 where p.role = 'STUDENT'
   and public.normalize_class_name(p.class_name) like '1 %'
   and not exists (
     select 1
     from public.certificates c
     where c.student_id = p.id
       and c.course_id = 'islam-agama-fitrah'
   );

-- ---------------------------------------------------------------------------
-- 4. Senarai kursus yang layak dipaparkan kepada pelajar
--    - Kursus aktif sentiasa dipaparkan.
--    - Kursus lain hanya muncul selepas semua kursus sebelumnya selesai.
-- ---------------------------------------------------------------------------
create or replace function public.list_my_courses()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_prefix text;
  v_active text;
  v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_profile
  from public.profiles
  where id = auth.uid();

  if not found then
    raise exception 'Profil tidak dijumpai.';
  end if;

  v_prefix := split_part(public.normalize_class_name(v_profile.class_name), ' ', 1);
  v_active := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name)
  );

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', c.id,
           'title', c.title,
           'subtitle', c.subtitle,
           'description', c.description,
           'sort_order', c.sort_order,
           'is_active', c.id = v_active,
           'completed', exists (
             select 1
             from public.certificates cert
             where cert.student_id = auth.uid()
               and cert.course_id = c.id
           ),
           'certificate_number', (
             select cert.certificate_number
             from public.certificates cert
             where cert.student_id = auth.uid()
               and cert.course_id = c.id
             limit 1
           ),
           'available', not exists (
             select 1
             from public.courses prev
             where prev.class_prefix = c.class_prefix
               and prev.sort_order < c.sort_order
               and not exists (
                 select 1
                 from public.certificates pcert
                 where pcert.student_id = auth.uid()
                   and pcert.course_id = prev.id
               )
           )
         ) order by c.sort_order), '[]'::jsonb)
    into v_result
  from public.courses c
  where c.class_prefix = v_prefix
    and (
      c.id = v_active
      or not exists (
        select 1
        from public.courses prev
        where prev.class_prefix = c.class_prefix
          and prev.sort_order < c.sort_order
          and not exists (
            select 1
            from public.certificates pcert
            where pcert.student_id = auth.uid()
              and pcert.course_id = prev.id
          )
      )
    );

  return coalesce(v_result, '[]'::jsonb);
end;
$$;

revoke all on function public.list_my_courses() from public;
grant execute on function public.list_my_courses() to authenticated;

-- ---------------------------------------------------------------------------
-- 5. Pilih / tukar kursus
--    Prasyarat disemak di server: semua kursus sebelumnya mesti selesai.
-- ---------------------------------------------------------------------------
create or replace function public.select_course(p_course_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_course public.courses;
  v_prefix text;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_profile
  from public.profiles
  where id = auth.uid();

  if not found then
    raise exception 'Profil tidak dijumpai.';
  end if;

  if not v_profile.profile_completed then
    raise exception 'Lengkapkan profil terlebih dahulu.';
  end if;

  select * into v_course
  from public.courses
  where id = p_course_id;

  if not found then
    raise exception 'Kursus tidak dijumpai.';
  end if;

  v_prefix := split_part(public.normalize_class_name(v_profile.class_name), ' ', 1);
  if v_course.class_prefix <> v_prefix then
    raise exception 'Kursus ini bukan untuk kelas anda.';
  end if;

  if exists (
    select 1
    from public.courses prev
    where prev.class_prefix = v_course.class_prefix
      and prev.sort_order < v_course.sort_order
      and not exists (
        select 1
        from public.certificates c
        where c.student_id = auth.uid()
          and c.course_id = prev.id
      )
  ) then
    raise exception 'Selesaikan kursus sebelumnya terlebih dahulu.';
  end if;

  update public.profiles
     set course_id = v_course.id,
         updated_at = now()
   where id = auth.uid();

  return jsonb_build_object(
    'id', v_course.id,
    'title', v_course.title,
    'subtitle', v_course.subtitle,
    'description', v_course.description,
    'sort_order', v_course.sort_order
  );
end;
$$;

revoke all on function public.select_course(text) from public;
grant execute on function public.select_course(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 6. Semua sijil pelajar (untuk halaman Sijil)
-- ---------------------------------------------------------------------------
create or replace function public.get_my_certificates()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(jsonb_agg(jsonb_build_object(
           'certificate_number', c.certificate_number,
           'student_name', c.student_name,
           'class_name', c.class_name,
           'issued_at', c.issued_at,
           'score', c.score,
           'total', c.total,
           'duration_seconds', c.duration_seconds,
           'course_id', c.course_id,
           'course_title', co.title,
           'course_subtitle', co.subtitle
         ) order by c.issued_at desc), '[]'::jsonb)
  from public.certificates c
  join public.courses co on co.id = c.course_id
  where c.student_id = auth.uid();
$$;

revoke all on function public.get_my_certificates() from public;
grant execute on function public.get_my_certificates() to authenticated;
-- ============================================================================
-- AUTO-GENERATED oleh scripts/generate-answer-keys.mjs
-- Kursus: Islam Agama Fitrah (islam-agama-fitrah)
-- Jalankan selepas 001, 002, 004, 005, 006 dan 009.
-- ============================================================================

-- Bersihkan metadata kursus ini sahaja (kemajuan pelajar tidak dipadam).
delete from public.question_keys where quiz_id in (select id from public.course_quizzes where course_id = 'islam-agama-fitrah');
delete from public.course_quizzes where course_id = 'islam-agama-fitrah';
delete from public.course_lessons where course_id = 'islam-agama-fitrah';

-- Metadata modul
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('iaf-modul-1', 'islam-agama-fitrah', 'Modul 1: Maksud Islam Agama Fitrah dan Keperluan Beragama', 1, 6, 'iaf-kuiz-modul-1', array['iaf-m1-s1', 'iaf-m1-s2', 'iaf-m1-s3', 'iaf-m1-s4', 'iaf-m1-s5', 'iaf-m1-s6']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('iaf-modul-2', 'islam-agama-fitrah', 'Modul 2: Islam Agama yang Benar dan Sesuai dengan Fitrah', 2, 7, 'iaf-kuiz-modul-2', array['iaf-m2-s1', 'iaf-m2-s2', 'iaf-m2-s3', 'iaf-m2-s4', 'iaf-m2-s5', 'iaf-m2-s6', 'iaf-m2-s7']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('iaf-modul-3', 'islam-agama-fitrah', 'Modul 3: Islam Agama yang Benar dan Diredhai Allah SWT', 3, 8, 'iaf-kuiz-modul-3', array['iaf-m3-s1', 'iaf-m3-s2', 'iaf-m3-s3', 'iaf-m3-s4', 'iaf-m3-s5', 'iaf-m3-s6', 'iaf-m3-s7', 'iaf-m3-s8']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('iaf-modul-4', 'islam-agama-fitrah', 'Modul 4: Ciri-Ciri Islam sebagai Agama Fitrah', 4, 6, 'iaf-kuiz-modul-4', array['iaf-m4-s1', 'iaf-m4-s2', 'iaf-m4-s3', 'iaf-m4-s4', 'iaf-m4-s5', 'iaf-m4-s6']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;

-- Metadata kuiz
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('iaf-kuiz-modul-1', 'islam-agama-fitrah', 'iaf-modul-1', 'Pengukuhan Modul 1 — Isi Tempat Kosong', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('iaf-kuiz-modul-2', 'islam-agama-fitrah', 'iaf-modul-2', 'Pengukuhan Modul 2 — Padanan', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('iaf-kuiz-modul-3', 'islam-agama-fitrah', 'iaf-modul-3', 'Pengukuhan Modul 3 — Betul atau Salah', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('iaf-kuiz-modul-4', 'islam-agama-fitrah', 'iaf-modul-4', 'Pengukuhan Modul 4 — Objektif', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('iaf-pentaksiran-akhir', 'islam-agama-fitrah', null, 'Pentaksiran Akhir — Islam Agama Fitrah', 'FINAL', 0, 20) on conflict (id) do update set course_id = excluded.course_id, lesson_id = null, title = excluded.title, kind = 'FINAL', passing_score = excluded.passing_score, question_count = excluded.question_count;

-- Kunci jawapan kuiz modul
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q1', 'iaf-kuiz-modul-1', 'MODULE', 'alam arwah', '{"correct":"alam arwah","accepted":["alam arwah"]}'::jsonb, 'FILL_BLANK', 'Berdasarkan Surah Al-A''raf ayat 172, pengakuan tauhid terhadap keesaan Allah SWT telah tertanam dalam roh setiap insan sejak di {{blank}}.', 1, 1, 'Surah Al-A''raf ayat 172 menyebut perjanjian roh manusia dengan Allah di alam arwah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q2', 'iaf-kuiz-modul-1', 'MODULE', 'Imam An-Nawawi', '{"correct":"Imam An-Nawawi","accepted":["Imam An-Nawawi"]}'::jsonb, 'FILL_BLANK', 'Dalam mensyarahkan hadis kelahiran bayi di atas fitrah, {{blank}} menjelaskan bahawa jumhur ulama berpendapat maksud al-Fitrah ialah agama Islam.', 1, 1, 'Imam An-Nawawi menjelaskan bahawa fitrah dalam hadis bermaksud agama Islam.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q3', 'iaf-kuiz-modul-1', 'MODULE', 'kesusahan', '{"correct":"kesusahan","accepted":["kesusahan"]}'::jsonb, 'FILL_BLANK', 'Apabila manusia berada dalam {{blank}} dan penderitaan, mereka pasti akan segera mencari Tuhan untuk memohon perlindungan.', 1, 1, 'Jiwa manusia mencari tempat bergantung terutamanya ketika ditimpa kesusahan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q4', 'iaf-kuiz-modul-1', 'MODULE', 'rumah ibadat', '{"correct":"rumah ibadat","accepted":["rumah ibadat"]}'::jsonb, 'FILL_BLANK', 'Bukti sejarah menunjukkan keperluan manusia kepada agama apabila {{blank}} pasti dibina dalam setiap kota.', 1, 1, 'Setiap tamadun manusia mempunyai rumah ibadat sebagai bukti keperluan beragama.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q5', 'iaf-kuiz-modul-1', 'MODULE', 'rekaan manusia', '{"correct":"rekaan manusia","accepted":["rekaan manusia"]}'::jsonb, 'FILL_BLANK', 'Semangat dan berhala yang disembah selain Allah SWT hanyalah {{blank}} semata-mata.', 1, 1, 'Semangat dan berhala ialah rekaan manusia serta makhluk ciptaan Allah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m2-q1-5', 'iaf-kuiz-modul-2', 'MODULE', null, '{"pairs":{"1":"C","2":"A","3":"E","4":"D","5":"B"}}'::jsonb, 'MATCHING', 'Padankan konsep atau dalil di Ruang A dengan huraian yang tepat di Ruang B.', 5, 5, '1-C: menjaga keturunan; 2-A: jual beli halal, riba haram; 3-E: menjaga akal; 4-D: zakat dan sedekah; 5-B: fitrah Allah ialah Islam dan tauhid.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q1', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Berdasarkan tafsir Imam Ibnu Kathir terhadap Surah Al-Maidah ayat 3, kesempurnaan Islam bermaksud umat manusia tidak lagi memerlukan nabi atau kitab baharu selepas Al-Quran.', 1, 1, 'Islam telah disempurnakan, maka tidak ada nabi atau kitab baharu selepas Al-Quran.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q2', 'iaf-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Surah Ali ''Imran ayat 85 menjelaskan bahawa amalan kebajikan orang yang menolak Islam tetap diterima untuk menyelamatkannya di akhirat.', 1, 1, 'Amalan orang yang menolak Islam tertolak dan mereka tergolong dalam kalangan orang yang rugi.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q3', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Menurut Imam An-Nawawi berdasarkan hadis riwayat Muslim, seruan kerasulan Nabi Muhammad SAW bersifat sejagat untuk seluruh umat manusia dan telah memansuhkan syariat terdahulu.', 1, 1, 'Kerasulan Nabi Muhammad SAW bersifat sejagat dan memansuhkan syariat terdahulu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q4', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Salah satu hujah akal kebenaran Islam ialah mukjizat Al-Quran yang kekal terpelihara daripada sebarang perubahan tangan manusia (tahrif).', 1, 1, 'Al-Quran terpelihara daripada tahrif dan menjadi hujah akal kebenaran Islam.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q5', 'iaf-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Konsep Tanzih dalam akidah Islam bermaksud menyamakan sifat Allah SWT dengan sifat kelemahan jasmani makhluk.', 1, 1, 'Tanzih bermaksud menyucikan Allah daripada sebarang sifat kekurangan, anak, sekutu atau kelemahan makhluk.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q1', 'iaf-kuiz-modul-4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang disokong oleh Surah Al-An''am ayat 162 bahawa sumber hukum dan matlamat hidup manusia hanyalah berpaksikan wahyu serta keredhaan Allah SWT?', 1, 1, 'Rabbaniyyah bermaksud Islam bersumberkan wahyu dan matlamatnya keredhaan Allah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q2', 'iaf-kuiz-modul-4', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang menghapuskan diskriminasi perkauman selari dengan perutusan Rasulullah SAW sebagai Rahmatan lil ''Alamin (Surah Al-Anbiya'': 107)?', 1, 1, '''Alamiyyah menunjukkan Islam sesuai untuk semua bangsa tanpa diskriminasi.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q3', 'iaf-kuiz-modul-4', 'MODULE', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang membuktikan syariat ini ialah satu sistem hidup menyeluruh (Nizam Kamil) merangkumi adab peribadi hingga pentadbiran negara (Surah An-Nahl: 89)?', 1, 1, 'Syumuliyyah bermaksud Islam lengkap dan menyeluruh dalam semua aspek kehidupan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q4', 'iaf-kuiz-modul-4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang menghubungkan amalan dunia dengan pembalasan akhirat sebagaimana firman Allah dalam Surah Al-Qasas ayat 77?', 1, 1, 'Ukhrawiyyah menekankan keseimbangan dunia dan akhirat serta pembalasan akhirat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q5', 'iaf-kuiz-modul-4', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang mengiktiraf kelemahan manusia dengan menyediakan prinsip kemudahan dan keringanan (rukhsah) berdasarkan Surah Al-Baqarah ayat 185?', 1, 1, 'Waqi''iyyah bersifat realistik dan menyediakan rukhsah ketika kesempitan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Kunci jawapan pentaksiran akhir
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q1', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Berdasarkan Surah Al-A''raf ayat 172, bilakah roh manusia telah membuat perjanjian asali (Misaq) mengakui Allah SWT sebagai Tuhan?', 1, 1, 'Perjanjian asali berlaku di alam arwah sebelum manusia dilahirkan ke dunia.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q2', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah maksud perumpamaan “anak binatang yang lahir sempurna tanpa telinga yang terpotong” dalam hadis riwayat Bukhari dan Muslim mengenai fitrah kelahiran?', 1, 1, 'Fitrah asal manusia ialah suci dan mentauhidkan Allah; pengaruh ibu bapa dan persekitaran boleh mengubahnya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q3', 'iaf-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Seorang musafir diberikan kelonggaran (rukhsah) untuk memendekkan solat dan berbuka puasa ketika menghadapi kesukaran perjalanan berdasarkan prinsip “Allah menghendaki kemudahan bagi kamu” (Surah Al-Baqarah: 185). Situasi ini mempraktikkan ciri Islam yang bersifat:', 1, 1, 'Waqi''iyyah menunjukkan Islam realistik dan menyediakan rukhsah ketika kesempitan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q4', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Analisiskan kaitan antara pengharaman judi (al-Maysir) dalam Surah Al-Maidah ayat 90 dengan pensyariatan zakat dalam Surah At-Taubah ayat 103 dari sudut Maqasid Syariah.', 1, 1, 'Judi menzalimi dan mencetuskan permusuhan; zakat menyucikan jiwa dan membina keadilan sosial.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q5', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Seseorang berpendapat bahawa semua agama di dunia hari ini adalah sama rata kebenarannya di sisi Tuhan selagi penganutnya berbuat baik sesama manusia. Nilaikan pendapat ini berdasarkan Surah Ali ''Imran ayat 85 dan huraian Imam At-Tabari.', 1, 1, 'Surah Ali ''Imran 3:85 menegaskan agama selain Islam tidak diterima selepas perutusan Nabi Muhammad SAW.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q6', 'iaf-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Anda diminta merangka satu modul bimbingan remaja bertemakan “Keseimbangan Dunia dan Akhirat” berpandukan Surah Al-Qasas ayat 77 (Ukhrawiyyah). Manakah antara rumusan aktiviti berikut yang paling menepati kehendak ayat tersebut?', 1, 1, 'Ukhrawiyyah menuntut keseimbangan usaha dunia dan akhirat, bukan meninggalkan salah satu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q7', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Dalam karya Al-Khasa''is al-''Ammah li al-Islam, Dr. Yusuf Al-Qaradawi menghuraikan bahawa Rabbaniyyah merangkumi sumber wahyu daripada Allah (Rabbaniyyat al-Masdar) dan matlamat mencari keredhaan-Nya (Rabbaniyyat al-Ghayah).', 1, 1, 'Rabbaniyyah merangkumi sumber wahyu dan matlamat keredhaan Allah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q8', 'iaf-pentaksiran-akhir', 'FINAL', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Syariat Islam diturunkan untuk mematikan terus naluri semula jadi manusia seperti keinginan berkahwin dan mencari harta kekayaan.', 1, 1, 'Syariat tidak mematikan fitrah, sebaliknya mengatur, menyucikan dan menyediakan saluran alternatif yang halal.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q9', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Berbeza dengan kitab-kitab terdahulu yang terdedah kepada pengubahan tangan manusia (tahrif), mukjizat Al-Quran kekal terpelihara secara autentik menjadi hujah akal kebenaran Islam.', 1, 1, 'Al-Quran terpelihara daripada tahrif dan menjadi hujah akal kebenaran Islam.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q10', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Sikap taksub perkauman yang merendahkan bangsa lain adalah bercanggah sama sekali dengan ciri ''Alamiyyah dalam ajaran Islam.', 1, 1, '''Alamiyyah menghapuskan diskriminasi perkauman dan menjadikan ketakwaan sebagai ukuran kemuliaan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q11-14', 'iaf-pentaksiran-akhir', 'FINAL', null, '{"pairs":{"11":"R","12":"S","13":"P","14":"Q"}}'::jsonb, 'MATCHING', 'Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.', 4, 4, '11-R: Tanzih; 12-S: al-Badil al-Halal; 13-P: Hifz al-''Aql; 14-Q: Syumuliyyah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q15', 'iaf-pentaksiran-akhir', 'FINAL', 'Surah Al-Maidah ayat 3', '{"correct":"Surah Al-Maidah ayat 3","accepted":["Surah Al-Maidah ayat 3"]}'::jsonb, 'FILL_BLANK', 'Dalil Al-Quran yang mengisytiharkan bahawa Allah SWT telah menyempurnakan agama Islam, mencukupkan nikmat-Nya dan meredhai Islam sebagai agama umat manusia ialah {{blank}}.', 1, 1, 'Surah Al-Maidah ayat 3 menyatakan kesempurnaan agama dan keredhaan Islam sebagai agama.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q16', 'iaf-pentaksiran-akhir', 'FINAL', 'riba', '{"correct":"riba","accepted":["riba"]}'::jsonb, 'FILL_BLANK', 'Dalam Surah Al-Baqarah ayat 276, Allah SWT menegaskan bahawa Dia melenyapkan keberkatan harta hasil {{blank}} dan menyuburkan keberkatan amalan sedekah.', 1, 1, 'Allah melenyapkan keberkatan riba dan menyuburkan keberkatan sedekah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q17', 'iaf-pentaksiran-akhir', 'FINAL', 'ketakwaan', '{"correct":"ketakwaan","accepted":["ketakwaan"]}'::jsonb, 'FILL_BLANK', 'Selari dengan prinsip ''Alamiyyah yang menghapuskan diskriminasi warna kulit dan bangsa, ukuran kemuliaan seseorang manusia di sisi Allah SWT hanyalah berasaskan {{blank}}.', 1, 1, '''Alamiyyah menjadikan ketakwaan sebagai ukuran kemuliaan, bukan bangsa atau warna kulit.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q18', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Bandingkan bagaimana hujah fitrah dalaman manusia (pandangan Ibnu Taymiyyah) dan bukti sejarah tamadun membuktikan bahawa manusia tidak boleh hidup tanpa agama. Pilih huraian yang paling tepat.', 1, 1, 'Fitrah manusia mencari Tuhan terutamanya ketika musibah, dan sejarah menunjukkan rumah ibadat dibina dalam setiap tamadun.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q19', 'iaf-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', '“Allah tidak mengharamkan ke atas hamba-Nya sesuatu perkara melainkan Dia telah menggantikannya dengan perkara halal yang lebih baik, lebih suci, dan mencukupi keperluan fitrah mereka.” (Ibnu Al-Qayyim). Pilih penilaian hujah yang paling tepat bagi membuktikan kebenaran kaedah di atas dalam kehidupan masyarakat hari ini.', 1, 1, 'Setiap larangan syariat disertai gantian halal yang lebih baik, seperti perkahwinan dan jual beli patuh syariah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q20', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Sebagai seorang pemimpin pelajar di sekolah yang berbilang kaum, pilih satu pelan tindakan dakwah bil-hal (melalui contoh teladan) yang paling berkesan untuk menonjolkan keindahan ciri Syumuliyyah, ''Alamiyyah dan Ukhrawiyyah Islam kepada rakan-rakan.', 1, 1, 'Dakwah bil-hal menonjolkan akhlak, kejujuran, kebersihan dan penghormatan kepada semua rakan tanpa paksaan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Pastikan tetapan lalai wujud.
insert into public.app_settings (key, value) values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '') on conflict (key) do nothing;
