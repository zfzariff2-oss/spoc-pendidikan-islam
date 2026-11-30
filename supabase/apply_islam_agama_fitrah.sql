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
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q1', 'iaf-kuiz-modul-1', 'MODULE', 'alam roh', '{"correct":"alam roh","accepted":["alam roh"]}'::jsonb, 'FILL_BLANK', 'Berdasarkan Surah Al-A''raf ayat 172, manusia telah pun mengakui Allah SWT sebagai Tuhan sejak berada di {{blank}}.', 1, 1, 'Surah Al-A''raf ayat 172 menceritakan janji roh manusia dengan Allah di alam roh.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q2', 'iaf-kuiz-modul-1', 'MODULE', 'ibu bapa', '{"correct":"ibu bapa","accepted":["ibu bapa"]}'::jsonb, 'FILL_BLANK', 'Setiap bayi lahir dalam keadaan suci (fitrah), namun suasana pembesaran dan didikan {{blank}} boleh menyebabkannya berubah kepada agama lain.', 1, 1, 'Didikan ibu bapa dan suasana sekeliling boleh mengubah seseorang daripada fitrah asalnya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q3', 'iaf-kuiz-modul-1', 'MODULE', 'kesusahan', '{"correct":"kesusahan","accepted":["kesusahan"]}'::jsonb, 'FILL_BLANK', 'Apabila manusia ditimpa {{blank}} dan penderitaan, mereka pasti akan segera mencari Tuhan untuk memohon perlindungan.', 1, 1, 'Jiwa manusia mencari Tuhan terutamanya ketika ditimpa kesusahan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q4', 'iaf-kuiz-modul-1', 'MODULE', 'rumah ibadat', '{"correct":"rumah ibadat","accepted":["rumah ibadat"]}'::jsonb, 'FILL_BLANK', 'Bukti sejarah menunjukkan manusia memerlukan agama apabila {{blank}} pasti dibina dalam setiap kota.', 1, 1, 'Setiap tamadun manusia mempunyai rumah ibadat sebagai bukti keperluan beragama.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m1-q5', 'iaf-kuiz-modul-1', 'MODULE', 'rekaan manusia', '{"correct":"rekaan manusia","accepted":["rekaan manusia"]}'::jsonb, 'FILL_BLANK', 'Berhala dan semangat yang disembah selain Allah SWT hanyalah {{blank}} semata-mata.', 1, 1, 'Berhala dan semangat ialah rekaan manusia dan tidak mampu memberi sebarang kuasa.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m2-q1-5', 'iaf-kuiz-modul-2', 'MODULE', null, '{"pairs":{"1":"C","2":"A","3":"E","4":"D","5":"B"}}'::jsonb, 'MATCHING', 'Padankan larangan Allah SWT di Ruang A dengan jalan keluar halal yang dibenarkan di Ruang B.', 5, 5, '1-C: zina diganti perkahwinan; 2-A: riba diganti jual beli; 3-E: arak diganti minuman halal; 4-D: judi dan mencuri diganti zakat serta sedekah; 5-B: Surah Ar-Rum ayat 30.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q1', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Dalam Surah Al-Maidah ayat 3, Allah SWT menyatakan bahawa Dia telah menyempurnakan agama Islam dan meredhainya sebagai agama kita.', 1, 1, 'Surah Al-Maidah ayat 3 menyatakan kesempurnaan agama dan keredhaan Islam sebagai agama.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q2', 'iaf-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Berdasarkan Surah Ali ''Imran ayat 85, orang yang mencari agama selain Islam tetap akan mendapat pahala dan selamat di akhirat.', 1, 1, 'Amalan orang yang menolak Islam tidak diterima dan mereka tergolong dalam kalangan orang yang rugi.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q3', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Selepas turunnya Al-Quran kepada Nabi Muhammad SAW, manusia tidak lagi memerlukan kitab suci atau nabi yang baharu.', 1, 1, 'Islam telah sempurna; tidak ada nabi atau kitab baharu selepas Al-Quran.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q4', 'iaf-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Kitab Al-Quran kekal terpelihara dan tidak pernah berubah kandungannya sejak diturunkan sehingga hari ini.', 1, 1, 'Al-Quran terpelihara daripada perubahan dan kekal asli sehingga hari ini.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m3-q5', 'iaf-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Ajaran Islam hanya sesuai diamalkan oleh orang yang tinggal di negara Arab sahaja.', 1, 1, 'Islam sesuai diamalkan oleh semua bangsa, di semua tempat dan sepanjang zaman.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q1', 'iaf-kuiz-modul-4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang bermaksud agama ini datang daripada wahyu Allah SWT iaitu Al-Quran dan hadis?', 1, 1, 'Rabbaniyyah bermaksud agama Islam bersumberkan wahyu Allah, iaitu Al-Quran dan hadis.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q2', 'iaf-kuiz-modul-4', 'MODULE', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang menunjukkan bahawa agama ini sesuai diamalkan oleh semua bangsa dan budaya di dunia?', 1, 1, '''Alamiyyah bermaksud Islam sesuai untuk seluruh manusia tanpa mengira bangsa dan budaya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q3', 'iaf-kuiz-modul-4', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang membuktikan ajarannya lengkap merangkumi semua keperluan hidup manusia dari hal peribadi hingga pentadbiran negara?', 1, 1, 'Syumuliyyah bermaksud Islam lengkap dan menyeluruh dalam semua aspek kehidupan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q4', 'iaf-kuiz-modul-4', 'MODULE', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang menjaga kesejahteraan jasmani dan rohani demi mencapai kebahagiaan di dunia serta di akhirat?', 1, 1, 'Ukhrawiyyah menjaga keseimbangan dunia dan akhirat serta kebahagiaan rohani.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-m4-q5', 'iaf-kuiz-modul-4', 'MODULE', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Apakah ciri Islam yang bermaksud praktikal, mudah diamalkan di semua tempat dan sepanjang zaman serta tidak membebankan manusia?', 1, 1, 'Waqi''iyyah bermaksud Islam realistik, mudah dan tidak membebankan manusia.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Kunci jawapan pentaksiran akhir
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q1', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah maksud setiap bayi dilahirkan dalam keadaan fitrah?', 1, 1, 'Fitrah bermaksud bayi dilahirkan dalam keadaan suci dan mengakui kebenaran tauhid.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q2', 'iaf-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Mengapakah Allah SWT mengharamkan perbuatan minum arak tetapi menghalalkan minuman jus buah-buahan?', 1, 1, 'Arak diharamkan untuk menjaga akal; jus buah-buahan ialah gantian halal yang berkhasiat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q3', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Pak Abu ingin mencari modal tambahan untuk membesarkan kedai runcitnya. Apakah cara yang dibenarkan oleh Islam supaya Pak Abu tidak terlibat dengan dosa riba?', 1, 1, 'Islam menghalalkan jual beli, pinjaman dan gadaian yang patuh syariah sebagai gantian kepada riba.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q4', 'iaf-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Ketika Ahmad sakit dan tidak mampu berdiri, Islam membenarkan Ahmad menunaikan solat secara duduk mengikut kemampuannya. Kemudahan yang praktikal ini menunjukkan ciri Islam sebagai agama yang bersifat:', 1, 1, 'Waqi''iyyah menunjukkan Islam realistik dan memberi kemudahan mengikut kemampuan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q5', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Ada orang mendakwa bahawa semua agama adalah sama sahaja dan sesiapa pun boleh masuk syurga walaupun menolak ajaran Islam. Apakah penilaian yang tepat terhadap dakwaan ini berdasarkan Surah Ali ''Imran ayat 85?', 1, 1, 'Surah Ali ''Imran 3:85 menegaskan agama selain Islam tidak diterima selepas perutusan Nabi Muhammad SAW.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q6', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Anda diminta membuat satu jadual harian pelajar cemerlang yang mengikut ciri Ukhrawiyyah (seimbang dunia dan akhirat). Pilih jadual aktiviti yang paling tepat:', 1, 1, 'Ukhrawiyyah menuntut keseimbangan usaha dunia dan akhirat, bukan meninggalkan salah satu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q7', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Ciri Rabbaniyyah bermaksud agama Islam bersumberkan wahyu Allah SWT iaitu daripada Al-Quran dan hadis.', 1, 1, 'Rabbaniyyah bermaksud Islam bersumberkan wahyu Allah, iaitu Al-Quran dan hadis.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q8', 'iaf-pentaksiran-akhir', 'FINAL', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Islam melarang terus perasaan kasih sayang antara lelaki dan perempuan serta mengharamkan perkahwinan.', 1, 1, 'Islam meraikan fitrah kasih sayang melalui jalan keluar yang halal, iaitu perkahwinan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q9', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Perbezaan utama antara Islam dengan kepercayaan rekaan manusia ialah Islam menyediakan jalan keluar yang halal bagi setiap perkara buruk yang dilarang.', 1, 1, 'Setiap larangan Allah disertai jalan keluar halal yang lebih baik.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q10', 'iaf-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Perbuatan mengejek rakan kerana perbezaan warna kulit dan bangsa adalah salah kerana bercanggah dengan ciri ''Alamiyyah dalam Islam.', 1, 1, '''Alamiyyah menghapuskan diskriminasi dan menjadikan ketakwaan sebagai ukuran kemuliaan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q11-14', 'iaf-pentaksiran-akhir', 'FINAL', null, '{"pairs":{"11":"R","12":"S","13":"P","14":"Q"}}'::jsonb, 'MATCHING', 'Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.', 4, 4, '11-R: ''Alamiyyah; 12-S: Surah Al-Maidah ayat 3; 13-P: zakat dan sedekah; 14-Q: Syumuliyyah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q15', 'iaf-pentaksiran-akhir', 'FINAL', 'keturunan', '{"correct":"keturunan","accepted":["keturunan"]}'::jsonb, 'FILL_BLANK', 'Allah SWT melarang perbuatan zina dan membenarkan perkahwinan bertujuan untuk menjaga nasab {{blank}} manusia.', 1, 1, 'Zina dilarang dan perkahwinan disyariatkan untuk menjaga nasab keturunan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q16', 'iaf-pentaksiran-akhir', 'FINAL', 'penindasan', '{"correct":"penindasan","accepted":["penindasan"]}'::jsonb, 'FILL_BLANK', 'Amalan riba diharamkan oleh Allah SWT dalam urusan pinjaman dan perniagaan untuk mengelakkan berlakunya {{blank}} terhadap orang yang susah.', 1, 1, 'Riba diharamkan untuk mengelakkan penindasan terhadap orang yang berhutang.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q17', 'iaf-pentaksiran-akhir', 'FINAL', 'ketakwaan', '{"correct":"ketakwaan","accepted":["ketakwaan"]}'::jsonb, 'FILL_BLANK', 'Dalam Islam yang bersifat sejagat (''Alamiyyah), kemuliaan seseorang di sisi Allah tidak diukur pada bangsa atau rupa paras, tetapi diukur pada tahap {{blank}}.', 1, 1, '''Alamiyyah menjadikan ketakwaan sebagai ukuran kemuliaan, bukan bangsa atau rupa paras.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q18', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Bagaimanakah bukti pada diri manusia sendiri dan bukti sejarah menunjukkan bahawa manusia sememangnya memerlukan agama dalam hidup mereka? Pilih huraian yang paling tepat.', 1, 1, 'Manusia mencari Tuhan ketika kesusahan, dan sejarah menunjukkan rumah ibadat dibina dalam setiap tamadun.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q19', 'iaf-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', '“Peraturan dan larangan dalam agama Islam bukanlah untuk menyusahkan kita, tetapi untuk melindungi keselamatan dan kebaikan hidup kita.” Pilih alasan yang paling tepat untuk menyokong pernyataan di atas.', 1, 1, 'Setiap larangan Allah bertujuan melindungi manusia dan disertai jalan keluar halal yang lebih baik.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('iaf-final-q20', 'iaf-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Sebagai seorang murid Tingkatan 1 di sekolah yang mempunyai rakan berbilang kaum, pilih tindakan terbaik yang boleh anda lakukan untuk menunjukkan keindahan ajaran Islam kepada rakan-rakan.', 1, 1, 'Dakwah bil-hal menonjolkan akhlak, kejujuran, kebersihan dan penghormatan kepada semua rakan tanpa paksaan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Pastikan tetapan lalai wujud.
insert into public.app_settings (key, value) values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '') on conflict (key) do nothing;
