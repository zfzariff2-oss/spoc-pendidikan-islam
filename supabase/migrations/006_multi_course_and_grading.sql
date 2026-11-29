-- ============================================================================
-- SPOC Pendidikan Islam — Multi-kursus, jenis soalan asal & semakan guru
-- Jalankan selepas 005_sequential_unlock.sql.
--
-- Perubahan utama:
--   1. Jadual courses + course_id pada profil, modul, kuiz, percubaan akhir
--      dan sijil.
--   2. Jenis soalan: MCQ, TRUE_FALSE, FILL_BLANK, MATCHING, SUBJECTIVE.
--   3. Pemarkahan automatik untuk MCQ/TF/isi tempat kosong/padanan.
--   4. Soalan subjektif disemak guru melalui RPC; sijil hanya dikeluarkan
--      selepas semua jawapan subjektif disemak.
--   5. Kelas Tingkatan 2 (2 AMANAH … 2 MURNI) diterima.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Jadual kursus
-- ---------------------------------------------------------------------------
create table if not exists public.courses (
  id text primary key,
  title text not null,
  subtitle text not null default '',
  description text not null default '',
  class_prefix text not null unique,
  created_at timestamptz not null default now()
);

insert into public.courses (id, title, subtitle, description, class_prefix)
values
  (
    'solat-mercu-kejayaan',
    'Solat Mercu Kejayaan',
    'Pendidikan Islam Tingkatan 1',
    'Kursus SPOC interaktif tentang solat: maksud, dalil, syarat, rukun, sunat, akibat meninggalkan solat, kelebihan dari sudut sains dan khusyuk.',
    '1'
  ),
  (
    'ketaatan-malaikat',
    'Ketaatan Malaikat',
    'Pendidikan Islam Tingkatan 2',
    'Kursus SPOC interaktif tentang ketaatan malaikat: pengertian dan dalil, nama dan tugas, perbezaan dengan manusia, serta hikmah beriman kepada malaikat.',
    '2'
  )
on conflict (id) do update set
  title = excluded.title,
  subtitle = excluded.subtitle,
  description = excluded.description,
  class_prefix = excluded.class_prefix;

-- ---------------------------------------------------------------------------
-- 2. course_id pada profil + trigger automatik daripada kelas
-- ---------------------------------------------------------------------------
alter table public.profiles
  add column if not exists course_id text references public.courses(id);

update public.profiles
   set course_id = case
     when public.normalize_class_name(class_name) like '2 %' then 'ketaatan-malaikat'
     else 'solat-mercu-kejayaan'
   end
 where course_id is null;

create index if not exists idx_profiles_course on public.profiles(course_id);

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
  limit 1;
$$;

revoke all on function public.course_id_for_class(text) from public;
grant execute on function public.course_id_for_class(text) to authenticated;

create or replace function public.set_profile_course()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
begin
  if new.class_name is not null
     and (tg_op = 'INSERT' or new.class_name is distinct from old.class_name) then
    new.course_id := public.course_id_for_class(new.class_name);
  end if;
  return new;
end;
$$;

drop trigger if exists set_profile_course_before on public.profiles;
create trigger set_profile_course_before
before insert or update of class_name on public.profiles
for each row execute function public.set_profile_course();

-- ---------------------------------------------------------------------------
-- 3. course_id pada modul & kuiz
-- ---------------------------------------------------------------------------
alter table public.course_lessons
  add column if not exists course_id text references public.courses(id)
  default 'solat-mercu-kejayaan';

alter table public.course_quizzes
  add column if not exists course_id text references public.courses(id)
  default 'solat-mercu-kejayaan';

update public.course_lessons set course_id = 'solat-mercu-kejayaan' where course_id is null;
update public.course_quizzes set course_id = 'solat-mercu-kejayaan' where course_id is null;

alter table public.course_lessons alter column course_id set not null;
alter table public.course_quizzes alter column course_id set not null;

create index if not exists idx_course_lessons_course on public.course_lessons(course_id, "order");
create index if not exists idx_course_quizzes_course on public.course_quizzes(course_id, kind);

-- ---------------------------------------------------------------------------
-- 4. course_id + status semakan pada percubaan akhir & sijil
-- ---------------------------------------------------------------------------
alter table public.final_assessment_attempts
  add column if not exists course_id text references public.courses(id)
  default 'solat-mercu-kejayaan';

alter table public.certificates
  add column if not exists course_id text references public.courses(id)
  default 'solat-mercu-kejayaan';

update public.final_assessment_attempts set course_id = 'solat-mercu-kejayaan' where course_id is null;
update public.certificates set course_id = 'solat-mercu-kejayaan' where course_id is null;

alter table public.final_assessment_attempts alter column course_id set not null;
alter table public.certificates alter column course_id set not null;

alter table public.final_assessment_attempts
  drop constraint if exists final_assessment_attempts_student_id_key;
alter table public.certificates
  drop constraint if exists certificates_student_id_key;

alter table public.final_assessment_attempts
  drop constraint if exists final_assessment_attempts_student_course_key;
alter table public.certificates
  drop constraint if exists certificates_student_course_key;

alter table public.final_assessment_attempts
  add constraint final_assessment_attempts_student_course_key unique (student_id, course_id);
alter table public.certificates
  add constraint certificates_student_course_key unique (student_id, course_id);

create index if not exists idx_final_course_ranking
  on public.final_assessment_attempts(course_id, submitted_at, score desc, duration_seconds asc);
create index if not exists idx_certificates_course
  on public.certificates(course_id, issued_at desc);

-- Status semakan untuk kuiz modul & pentaksiran akhir.
alter table public.quiz_attempts
  add column if not exists grading_status text not null default 'AUTO';
alter table public.quiz_attempts
  add column if not exists graded_by uuid references public.profiles(id);
alter table public.quiz_attempts
  add column if not exists graded_at timestamptz;
alter table public.quiz_attempts
  add column if not exists feedback text not null default '';
alter table public.quiz_attempts
  add column if not exists review jsonb not null default '[]'::jsonb;

alter table public.final_assessment_attempts
  add column if not exists grading_status text not null default 'AUTO';
alter table public.final_assessment_attempts
  add column if not exists graded_by uuid references public.profiles(id);
alter table public.final_assessment_attempts
  add column if not exists graded_at timestamptz;
alter table public.final_assessment_attempts
  add column if not exists feedback text not null default '';
alter table public.final_assessment_attempts
  add column if not exists review jsonb not null default '[]'::jsonb;

alter table public.quiz_attempts drop constraint if exists quiz_attempts_grading_status_check;
alter table public.quiz_attempts
  add constraint quiz_attempts_grading_status_check
  check (grading_status in ('AUTO', 'PENDING', 'GRADED'));

alter table public.final_assessment_attempts drop constraint if exists final_assessment_attempts_grading_status_check;
alter table public.final_assessment_attempts
  add constraint final_assessment_attempts_grading_status_check
  check (grading_status in ('AUTO', 'PENDING', 'GRADED'));

-- ---------------------------------------------------------------------------
-- 5. question_keys: sokong semua jenis soalan
-- ---------------------------------------------------------------------------
alter table public.question_keys alter column correct_answer drop not null;
alter table public.question_keys drop constraint if exists question_keys_correct_answer_check;

alter table public.question_keys
  add column if not exists answer_key jsonb not null default '{}'::jsonb;
alter table public.question_keys
  add column if not exists question_type text not null default 'MCQ';
alter table public.question_keys
  add column if not exists question_text text not null default '';
alter table public.question_keys
  add column if not exists sub_question_count int not null default 1;
alter table public.question_keys
  add column if not exists model_answer text;
alter table public.question_keys
  add column if not exists rubric jsonb;

alter table public.question_keys drop constraint if exists question_keys_question_type_check;
alter table public.question_keys
  add constraint question_keys_question_type_check
  check (question_type in ('MCQ', 'TRUE_FALSE', 'FILL_BLANK', 'MATCHING', 'SUBJECTIVE'));

update public.question_keys
   set answer_key = jsonb_build_object('correct', correct_answer)
 where answer_key = '{}'::jsonb
   and correct_answer is not null;

create index if not exists idx_question_keys_quiz
  on public.question_keys(quiz_id, question_type);

-- Backfill semakan jawapan untuk percubaan akhir T1 yang sudah wujud.
update public.final_assessment_attempts fa
   set review = coalesce((
     select jsonb_agg(jsonb_build_object(
              'question_id', qk.question_id,
              'question_type', qk.question_type,
              'given', coalesce(fa.answers->>qk.question_id, ''),
              'given_pairs', case
                when jsonb_typeof(fa.answers->qk.question_id) = 'object'
                then fa.answers->qk.question_id
                else null
              end,
              'correct_answer', qk.correct_answer,
              'correct_pairs', qk.answer_key->'pairs',
              'is_correct', (fa.answers->>qk.question_id = qk.correct_answer),
              'awarded_points', case
                when fa.answers->>qk.question_id = qk.correct_answer then qk.points
                else 0
              end,
              'points', qk.points,
              'pending', false,
              'feedback', '',
              'explanation', qk.explanation
            ) order by qk.question_id)
     from public.question_keys qk
     join public.course_quizzes fq
       on fq.id = qk.quiz_id
      and fq.course_id = fa.course_id
      and fq.kind = 'FINAL'
   ), '[]'::jsonb)
 where fa.submitted_at is not null
   and (fa.review is null or fa.review = '[]'::jsonb);

-- ---------------------------------------------------------------------------
-- 6. Jadual pemarkahan subjektif
-- ---------------------------------------------------------------------------
create table if not exists public.attempt_grades (
  id uuid primary key default gen_random_uuid(),
  attempt_type text not null check (attempt_type in ('QUIZ', 'FINAL')),
  attempt_id uuid not null,
  question_id text not null references public.question_keys(question_id) on delete cascade,
  awarded_points int not null default 0 check (awarded_points >= 0),
  feedback text not null default '',
  graded_by uuid references public.profiles(id),
  graded_at timestamptz not null default now(),
  unique (attempt_type, attempt_id, question_id)
);

create index if not exists idx_attempt_grades_attempt
  on public.attempt_grades(attempt_type, attempt_id);

alter table public.attempt_grades enable row level security;
revoke all on public.attempt_grades from anon, authenticated;

-- ---------------------------------------------------------------------------
-- 7. Helper pemarkahan
-- ---------------------------------------------------------------------------
create or replace function public.normalize_answer(p_text text)
returns text
language sql
immutable
as $$
  select regexp_replace(
    regexp_replace(lower(trim(coalesce(p_text, ''))), '\s+', ' ', 'g'),
    '[.,;:!?]+$',
    '',
    'g'
  );
$$;

revoke all on function public.normalize_answer(text) from public;

create or replace function public.score_question(
  p_type text,
  p_answer_key jsonb,
  p_correct_answer text,
  p_points int,
  p_given jsonb
)
returns numeric
language plpgsql
immutable
as $$
declare
  v_given_text text := trim(coalesce(p_given #>> '{}', ''));
  v_key text;
  v_ok int := 0;
begin
  if p_given is null then
    return 0;
  end if;

  if p_type in ('MCQ', 'TRUE_FALSE') then
    v_key := coalesce(p_answer_key->>'correct', p_correct_answer);
    return case
      when upper(v_given_text) = upper(coalesce(v_key, '')) then p_points
      else 0
    end;
  end if;

  if p_type = 'FILL_BLANK' then
    if public.normalize_answer(v_given_text) =
       public.normalize_answer(coalesce(p_answer_key->>'correct', p_correct_answer)) then
      return p_points;
    end if;
    if exists (
      select 1
      from jsonb_array_elements_text(coalesce(p_answer_key->'accepted', '[]'::jsonb)) a
      where public.normalize_answer(a) = public.normalize_answer(v_given_text)
    ) then
      return p_points;
    end if;
    return 0;
  end if;

  if p_type = 'MATCHING' then
    select count(*) into v_ok
    from jsonb_each_text(coalesce(p_answer_key->'pairs', '{}'::jsonb)) e
    where upper(trim(coalesce(p_given->>e.key, ''))) = upper(trim(e.value));
    return least(v_ok, p_points);
  end if;

  return 0;
end;
$$;

revoke all on function public.score_question(text, jsonb, text, int, jsonb) from public;

-- ---------------------------------------------------------------------------
-- 8. Kira semula markah percubaan (auto + subjektif)
-- ---------------------------------------------------------------------------
create or replace function public.recalc_attempt_score(
  p_attempt_type text,
  p_attempt_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quiz_id text;
  v_quiz public.course_quizzes;
  v_student_id uuid;
  v_answers jsonb;
  v_course_id text;
  v_duration int;
  v_attempt_quiz public.quiz_attempts;
  v_attempt_final public.final_assessment_attempts;
  v_profile public.profiles;
  v_key public.question_keys;
  v_given jsonb;
  v_score numeric := 0;
  v_total numeric := 0;
  v_points numeric;
  v_awarded int;
  v_pending int := 0;
  v_feedback text;
  v_review jsonb := '[]'::jsonb;
  v_pct int;
  v_passed boolean;
  v_grading_status text;
  v_cert text;
  v_rank int;
  v_is_correct boolean;
  v_submitted_at timestamptz;
  v_lesson_completed boolean;
begin
  if p_attempt_type = 'QUIZ' then
    select * into v_attempt_quiz
    from public.quiz_attempts
    where id = p_attempt_id
    for update;
    if not found then
      raise exception 'Percubaan kuiz tidak dijumpai.';
    end if;
    v_quiz_id := v_attempt_quiz.quiz_id;
    v_student_id := v_attempt_quiz.student_id;
    v_answers := v_attempt_quiz.answers;
  elsif p_attempt_type = 'FINAL' then
    select * into v_attempt_final
    from public.final_assessment_attempts
    where id = p_attempt_id
    for update;
    if not found then
      raise exception 'Percubaan pentaksiran tidak dijumpai.';
    end if;
    v_student_id := v_attempt_final.student_id;
    v_answers := v_attempt_final.answers;
    v_course_id := v_attempt_final.course_id;
    v_duration := coalesce(v_attempt_final.duration_seconds, 0);
    v_submitted_at := coalesce(v_attempt_final.submitted_at, now());
    select * into v_quiz
    from public.course_quizzes
    where course_id = v_course_id and kind = 'FINAL'
    limit 1;
    if not found then
      raise exception 'Pentaksiran akhir tidak dijumpai.';
    end if;
    v_quiz_id := v_quiz.id;
  else
    raise exception 'Jenis percubaan tidak sah.';
  end if;

  if p_attempt_type = 'QUIZ' then
    select * into v_quiz from public.course_quizzes where id = v_quiz_id;
    if not found then
      raise exception 'Kuiz tidak dijumpai.';
    end if;
    select course_id into v_course_id
    from public.course_lessons
    where id = v_quiz.lesson_id;
  end if;

  select * into v_profile from public.profiles where id = v_student_id;

  for v_key in
    select * from public.question_keys
    where quiz_id = v_quiz_id
    order by question_id
  loop
    v_given := v_answers -> v_key.question_id;
    v_total := v_total + v_key.points;
    v_awarded := 0;
    v_feedback := '';
    v_is_correct := false;

    if v_key.question_type = 'SUBJECTIVE' then
      select g.awarded_points, coalesce(g.feedback, '')
        into v_awarded, v_feedback
      from public.attempt_grades g
      where g.attempt_type = p_attempt_type
        and g.attempt_id = p_attempt_id
        and g.question_id = v_key.question_id;

      if not found then
        v_pending := v_pending + 1;
        v_awarded := 0;
      else
        v_awarded := least(greatest(v_awarded, 0), v_key.points);
        v_is_correct := v_awarded >= v_key.points;
      end if;
      v_points := v_awarded;
    else
      v_points := public.score_question(
        v_key.question_type,
        v_key.answer_key,
        v_key.correct_answer,
        v_key.points,
        v_given
      );
      v_awarded := v_points::int;
      v_is_correct := v_points >= v_key.points;
    end if;

    v_score := v_score + v_points;
    v_review := v_review || jsonb_build_array(jsonb_build_object(
      'question_id', v_key.question_id,
      'question_type', v_key.question_type,
      'given', case
        when jsonb_typeof(v_given) = 'object' then null
        else coalesce(v_given #>> '{}', '')
      end,
      'given_pairs', case
        when jsonb_typeof(v_given) = 'object' then v_given
        else null
      end,
      'correct_answer', v_key.correct_answer,
      'correct_pairs', v_key.answer_key->'pairs',
      'is_correct', v_is_correct,
      'awarded_points', v_awarded,
      'points', v_key.points,
      'pending', (
        v_key.question_type = 'SUBJECTIVE'
        and not exists (
          select 1 from public.attempt_grades g
          where g.attempt_type = p_attempt_type
            and g.attempt_id = p_attempt_id
            and g.question_id = v_key.question_id
        )
      ),
      'feedback', v_feedback,
      'explanation', v_key.explanation
    ));
  end loop;

  if v_total <= 0 then
    raise exception 'Kuiz belum mempunyai soalan.';
  end if;

  v_pct := round(v_score / v_total * 100)::int;
  v_passed := v_pct >= v_quiz.passing_score;

  if v_pending > 0 then
    v_grading_status := 'PENDING';
    v_passed := false;
  elsif exists (
    select 1 from public.question_keys
    where quiz_id = v_quiz_id and question_type = 'SUBJECTIVE'
  ) then
    v_grading_status := 'GRADED';
  else
    v_grading_status := 'AUTO';
  end if;

  if p_attempt_type = 'QUIZ' then
    update public.quiz_attempts
       set score = v_score::int,
           total = v_total::int,
           percentage = v_pct,
           passed = v_passed,
           grading_status = v_grading_status,
           review = v_review,
           graded_by = case
             when v_pending = 0 then (
               select g.graded_by from public.attempt_grades g
               where g.attempt_type = p_attempt_type and g.attempt_id = p_attempt_id
               order by g.graded_at desc limit 1
             )
             else graded_by
           end,
           graded_at = case when v_pending = 0 then now() else graded_at end
     where id = p_attempt_id;

    perform public.recalc_lesson_progress(v_student_id, v_quiz.lesson_id);

    select coalesce((public.recalc_lesson_progress(v_student_id, v_quiz.lesson_id)->>'completed')::boolean, false)
      into v_lesson_completed;
  else
    update public.final_assessment_attempts
       set score = v_score::int,
           total = v_total::int,
           percentage = v_pct,
           grading_status = v_grading_status,
           review = v_review,
           graded_by = case
             when v_pending = 0 then (
               select g.graded_by from public.attempt_grades g
               where g.attempt_type = p_attempt_type and g.attempt_id = p_attempt_id
               order by g.graded_at desc limit 1
             )
             else graded_by
           end,
           graded_at = case when v_pending = 0 then now() else graded_at end
     where id = p_attempt_id;

    if v_pending = 0 then
      insert into public.certificates
        (certificate_number, course_id, student_id, student_name, class_name, issued_at, score, total, duration_seconds)
      values
        (
          public.next_certificate_number(),
          v_course_id,
          v_student_id,
          v_profile.full_name,
          v_profile.class_name,
          now(),
          v_score::int,
          v_total::int,
          v_duration
        )
      on conflict (student_id, course_id) do nothing;

      select certificate_number into v_cert
      from public.certificates
      where student_id = v_student_id and course_id = v_course_id;

      update public.final_assessment_attempts
         set certificate_number = v_cert
       where id = p_attempt_id;

      v_rank := public.rank_for(v_course_id, v_score::int, v_duration, v_submitted_at);
    else
      v_cert := null;
      v_rank := null;
    end if;
  end if;

  return jsonb_build_object(
    'score', v_score::int,
    'total', v_total::int,
    'percentage', v_pct,
    'passed', v_passed,
    'passing_score', v_quiz.passing_score,
    'grading_status', v_grading_status,
    'pending_count', v_pending,
    'certificate_number', v_cert,
    'rank', v_rank,
    'lesson_completed', v_lesson_completed,
    'review', v_review
  );
end;
$$;

revoke all on function public.recalc_attempt_score(text, uuid) from public;

-- ---------------------------------------------------------------------------
-- 9. Senarai kelas: tambah Tingkatan 2
-- ---------------------------------------------------------------------------
create or replace function public.is_valid_class(p_class text)
returns boolean
language sql
immutable
as $$
  select public.normalize_class_name(p_class) = any (array[
    '1 AMANAH', '1 BUDIMAN', '1 CEKAL', '1 DAMAI', '1 EHSAN',
    '1 FIKRAH', '1 GIGIH', '1 JUJUR', '1 IKHLAS', '1 KUKUH', '1 MURNI',
    '2 AMANAH', '2 BUDIMAN', '2 CEKAL', '2 DAMAI', '2 EHSAN',
    '2 FIKRAH', '2 GIGIH', '2 JUJUR', '2 IKHLAS', '2 KUKUH', '2 MURNI'
  ]::text[]);
$$;

revoke all on function public.is_valid_class(text) from public;
grant execute on function public.is_valid_class(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 10. Semua modul selesai? (mengikut kursus pelajar)
-- ---------------------------------------------------------------------------
create or replace function public.has_completed_all_modules(p_student_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  with target as (
    select coalesce(course_id, 'solat-mercu-kejayaan') as course_id
    from public.profiles
    where id = p_student_id
  )
  select
    not exists (
      select 1
      from public.course_lessons cl
      cross join target t
      left join public.lesson_progress lp
        on lp.lesson_id = cl.id
       and lp.student_id = p_student_id
       and lp.completed = true
      where cl.course_id = t.course_id
        and lp.lesson_id is null
    )
    and exists (
      select 1
      from public.course_lessons cl
      cross join target t
      where cl.course_id = t.course_id
    );
$$;

revoke all on function public.has_completed_all_modules(uuid) from public;

-- ---------------------------------------------------------------------------
-- 11. Kunci modul berurutan mengikut kursus
-- ---------------------------------------------------------------------------
create or replace function public.is_lesson_unlocked(p_student_id uuid, p_lesson_id text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  with target as (
    select course_id, "order"
    from public.course_lessons
    where id = p_lesson_id
  ),
  student as (
    select coalesce(
      course_id,
      public.course_id_for_class(class_name),
      'solat-mercu-kejayaan'
    ) as course_id
    from public.profiles
    where id = p_student_id
  )
  select coalesce((
    select case
      when t."order" = 1 then true
      when exists (
        select 1
        from public.lesson_progress self
        where self.student_id = p_student_id
          and self.lesson_id = p_lesson_id
          and self.completed = true
      ) then true
      else not exists (
        select 1
        from public.course_lessons prev
        where prev.course_id = t.course_id
          and prev."order" < t."order"
          and not exists (
            select 1
            from public.lesson_progress lp
            where lp.student_id = p_student_id
              and lp.lesson_id = prev.id
              and lp.completed = true
          )
      )
    end
    from target t
    join student s on s.course_id = t.course_id
  ), false);
$$;

revoke all on function public.is_lesson_unlocked(uuid, text) from public;

-- ---------------------------------------------------------------------------
-- 12. Ranking mengikut kursus
-- ---------------------------------------------------------------------------
drop function if exists public.rank_for(int, int, timestamptz);

create or replace function public.rank_for(
  p_course_id text,
  p_score int,
  p_duration int,
  p_submitted_at timestamptz
)
returns int
language sql
stable
security definer
set search_path = public
as $$
  select count(*)::int + 1
  from public.final_assessment_attempts a
  where a.course_id = p_course_id
    and a.submitted_at is not null
    and (
      a.score > p_score
      or (a.score = p_score and coalesce(a.duration_seconds, 0) < coalesce(p_duration, 0))
      or (
        a.score = p_score
        and coalesce(a.duration_seconds, 0) = coalesce(p_duration, 0)
        and a.submitted_at < p_submitted_at
      )
    );
$$;

revoke all on function public.rank_for(text, int, int, timestamptz) from public;

-- ---------------------------------------------------------------------------
-- 13. Dashboard pelajar mengikut kursus
-- ---------------------------------------------------------------------------
create or replace function public.get_dashboard()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_course public.courses;
  v_course_id text;
  v_lessons jsonb;
  v_total_lessons int;
  v_completed_lessons int;
  v_course_pct int;
  v_quiz public.course_quizzes;
  v_attempt public.final_assessment_attempts;
  v_final jsonb;
  v_cert jsonb;
  v_all_complete boolean;
  v_rank int;
  v_pending int;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then
    raise exception 'Profil tidak dijumpai.';
  end if;

  v_course_id := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name),
    'solat-mercu-kejayaan'
  );

  select * into v_course from public.courses where id = v_course_id;
  if not found then
    select * into v_course from public.courses where id = 'solat-mercu-kejayaan';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'lesson_id', t.id,
           'title', t.title,
           'order', t."order",
           'total_slides', t.total_slides,
           'slides_viewed', t.slides_viewed,
           'percentage', t.percentage,
           'quiz_passed', t.quiz_passed,
           'completed', t.completed,
           'slides_completed', t.slides_completed,
           'unlocked', t.unlocked
         ) order by t."order"), '[]'::jsonb)
    into v_lessons
  from (
    select cl.id, cl.title, cl."order", cl.total_slides, cl.quiz_id,
           coalesce(lp.slides_viewed, 0) as slides_viewed,
           case when cl.total_slides = 0 then 0
                else round(coalesce(lp.slides_viewed, 0)::numeric / cl.total_slides * 100)::int
           end as percentage,
           exists(
             select 1 from public.quiz_attempts qa
             where qa.student_id = auth.uid()
               and qa.quiz_id = cl.quiz_id
               and qa.passed = true
           ) as quiz_passed,
           coalesce(lp.completed, false) as completed,
           (coalesce(lp.slides_viewed, 0) >= cl.total_slides) as slides_completed,
           case
             when cl."order" = 1 then true
             when coalesce(lp.completed, false) then true
             else not exists (
               select 1
               from public.course_lessons prev
               where prev.course_id = cl.course_id
                 and prev."order" < cl."order"
                 and not exists (
                   select 1
                   from public.lesson_progress prev_lp
                   where prev_lp.student_id = auth.uid()
                     and prev_lp.lesson_id = prev.id
                     and prev_lp.completed = true
                 )
             )
           end as unlocked
    from public.course_lessons cl
    left join public.lesson_progress lp
      on lp.lesson_id = cl.id and lp.student_id = auth.uid()
    where cl.course_id = v_course_id
  ) t;

  select count(*) into v_total_lessons
  from public.course_lessons
  where course_id = v_course_id;

  select count(*) into v_completed_lessons
  from public.lesson_progress lp
  join public.course_lessons cl on cl.id = lp.lesson_id
  where lp.student_id = auth.uid()
    and lp.completed = true
    and cl.course_id = v_course_id;

  v_course_pct := case when v_total_lessons = 0 then 0
                       else round(v_completed_lessons::numeric / v_total_lessons * 100)::int end;

  v_all_complete := public.has_completed_all_modules(auth.uid());

  select * into v_quiz
  from public.course_quizzes
  where course_id = v_course_id and kind = 'FINAL'
  limit 1;

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid()
    and course_id = v_course_id;

  if v_attempt.id is null then
    if v_all_complete then
      v_final := jsonb_build_object('status', 'READY');
    else
      v_final := jsonb_build_object(
        'status', 'LOCKED',
        'locked_reason', 'Selesaikan semua modul dahulu.'
      );
    end if;
  elsif v_attempt.submitted_at is not null then
    if v_attempt.grading_status = 'PENDING' then
      select count(*) into v_pending
      from public.question_keys qk
      where qk.quiz_id = v_quiz.id
        and qk.question_type = 'SUBJECTIVE'
        and not exists (
          select 1 from public.attempt_grades g
          where g.attempt_type = 'FINAL'
            and g.attempt_id = v_attempt.id
            and g.question_id = qk.question_id
        );

      v_final := jsonb_build_object(
        'status', 'PENDING_GRADING',
        'attempt_id', v_attempt.id,
        'started_at', v_attempt.started_at,
        'submitted_at', v_attempt.submitted_at,
        'duration_seconds', v_attempt.duration_seconds,
        'score', v_attempt.score,
        'total', v_attempt.total,
        'percentage', v_attempt.percentage,
        'pending_count', v_pending
      );
    else
      v_rank := public.rank_for(
        v_course_id,
        v_attempt.score,
        v_attempt.duration_seconds,
        v_attempt.submitted_at
      );
      v_final := jsonb_build_object(
        'status', 'SUBMITTED',
        'attempt_id', v_attempt.id,
        'started_at', v_attempt.started_at,
        'submitted_at', v_attempt.submitted_at,
        'duration_seconds', v_attempt.duration_seconds,
        'score', v_attempt.score,
        'total', v_attempt.total,
        'percentage', v_attempt.percentage,
        'certificate_number', v_attempt.certificate_number,
        'rank', v_rank
      );
    end if;
  else
    v_final := jsonb_build_object(
      'status', 'IN_PROGRESS',
      'attempt_id', v_attempt.id,
      'started_at', v_attempt.started_at,
      'total', v_attempt.total
    );
  end if;

  select jsonb_build_object(
           'certificate_number', c.certificate_number,
           'student_name', c.student_name,
           'class_name', c.class_name,
           'issued_at', c.issued_at,
           'score', c.score,
           'total', c.total,
           'duration_seconds', c.duration_seconds
         )
    into v_cert
  from public.certificates c
  where c.student_id = auth.uid()
    and c.course_id = v_course_id;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
      'course_id', v_course_id,
      'role', v_profile.role,
      'profile_completed', v_profile.profile_completed,
      'created_at', v_profile.created_at
    ),
    'course', jsonb_build_object(
      'id', v_course.id,
      'title', v_course.title,
      'subtitle', v_course.subtitle,
      'description', v_course.description,
      'class_prefix', v_course.class_prefix
    ),
    'lessons', v_lessons,
    'completed_lessons', v_completed_lessons,
    'total_lessons', v_total_lessons,
    'course_percentage', v_course_pct,
    'final', v_final,
    'certificate', v_cert
  );
end;
$$;

revoke all on function public.get_dashboard() from public;
grant execute on function public.get_dashboard() to authenticated;

-- ---------------------------------------------------------------------------
-- 14. Hantar kuiz modul — semua jenis soalan
-- ---------------------------------------------------------------------------
create or replace function public.submit_quiz(p_quiz_id text, p_answers jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_quiz public.course_quizzes;
  v_course_id text;
  v_attempt_id uuid;
  v_result jsonb;
  v_total_slides int;
  v_slides_viewed int;
  v_config_total int;
  v_total_points int;
  v_key public.question_keys;
  v_given jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;
  if jsonb_typeof(p_answers) <> 'object' then
    raise exception 'Jawapan tidak sah.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed then
    raise exception 'Lengkapkan profil terlebih dahulu.';
  end if;

  select * into v_quiz from public.course_quizzes where id = p_quiz_id;
  if not found or v_quiz.kind <> 'MODULE' then
    raise exception 'Kuiz tidak dijumpai.';
  end if;

  v_course_id := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name),
    'solat-mercu-kejayaan'
  );
  if v_quiz.course_id <> v_course_id then
    raise exception 'Kuiz ini bukan untuk kursus anda.';
  end if;

  if not public.is_lesson_unlocked(auth.uid(), v_quiz.lesson_id) then
    raise exception 'Modul ini masih dikunci. Selesaikan modul sebelumnya dahulu.';
  end if;

  select total_slides into v_total_slides
  from public.course_lessons where id = v_quiz.lesson_id;

  select count(*) into v_slides_viewed
  from public.slide_progress
  where student_id = auth.uid() and lesson_id = v_quiz.lesson_id;

  if v_total_slides is not null and v_slides_viewed < v_total_slides then
    raise exception 'Selesaikan semua nota modul ini dahulu (% daripada % slaid).',
      v_slides_viewed, v_total_slides;
  end if;

  if exists (
    select 1 from public.quiz_attempts
    where student_id = auth.uid()
      and quiz_id = p_quiz_id
      and grading_status = 'PENDING'
  ) then
    raise exception 'Jawapan anda sedang disemak guru. Sila tunggu semakan sebelum mencuba lagi.';
  end if;

  select coalesce(sum(sub_question_count), 0), coalesce(sum(points), 0)
    into v_config_total, v_total_points
  from public.question_keys
  where quiz_id = p_quiz_id;

  if v_config_total <> v_quiz.question_count then
    raise exception 'Konfigurasi kuiz tidak sah.';
  end if;

  if exists (
    select 1 from public.question_keys qk
    where qk.quiz_id = p_quiz_id and not (p_answers ? qk.question_id)
  ) then
    raise exception 'Jawapan tidak lengkap.';
  end if;

  for v_key in
    select * from public.question_keys where quiz_id = p_quiz_id
  loop
    v_given := p_answers -> v_key.question_id;

    if v_key.question_type = 'MATCHING' then
      if jsonb_typeof(v_given) <> 'object' then
        raise exception 'Jawapan padanan tidak sah.';
      end if;
      if exists (
        select 1
        from jsonb_object_keys(coalesce(v_key.answer_key->'pairs', '{}'::jsonb)) k
        where not (v_given ? k)
      ) then
        raise exception 'Padankan semua pasangan.';
      end if;
    else
      if v_given is null or length(trim(coalesce(v_given #>> '{}', ''))) = 0 then
        raise exception 'Jawab semua soalan.';
      end if;
      if v_key.question_type = 'SUBJECTIVE'
         and length(trim(coalesce(v_given #>> '{}', ''))) < 3 then
        raise exception 'Jawapan subjektif terlalu pendek.';
      end if;
    end if;
  end loop;

  insert into public.quiz_attempts
    (student_id, quiz_id, score, total, percentage, passed, answers, grading_status)
  values
    (auth.uid(), p_quiz_id, 0, v_total_points, 0, false, p_answers, 'PENDING')
  returning id into v_attempt_id;

  v_result := public.recalc_attempt_score('QUIZ', v_attempt_id);

  perform public.enqueue_sheet_sync('QUIZ_ATTEMPT', jsonb_build_object(
    'attempt_id', v_attempt_id,
    'student_id', auth.uid(),
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'course_id', v_course_id,
    'quiz_id', p_quiz_id,
    'quiz_title', v_quiz.title,
    'score', (v_result->>'score')::int,
    'total', (v_result->>'total')::int,
    'percentage', (v_result->>'percentage')::int,
    'passed', (v_result->>'passed')::boolean,
    'grading_status', v_result->>'grading_status',
    'pending_count', (v_result->>'pending_count')::int,
    'completed_at', now()
  ));

  return v_result;
end;
$$;

revoke all on function public.submit_quiz(text, jsonb) from public;
grant execute on function public.submit_quiz(text, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- 15. Mula / sambung pentaksiran akhir mengikut kursus
-- ---------------------------------------------------------------------------
create or replace function public.start_final_assessment()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_quiz public.course_quizzes;
  v_attempt public.final_assessment_attempts;
  v_course_id text;
  v_rank int;
  v_pending int;
  v_total_points int;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed
     or v_profile.full_name is null
     or v_profile.class_name is null then
    raise exception 'Lengkapkan nama penuh dan kelas terlebih dahulu.';
  end if;

  v_course_id := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name),
    'solat-mercu-kejayaan'
  );

  if not public.has_completed_all_modules(auth.uid()) then
    raise exception 'Selesaikan semua modul dahulu sebelum pentaksiran akhir.';
  end if;

  select * into v_quiz
  from public.course_quizzes
  where course_id = v_course_id and kind = 'FINAL'
  limit 1;
  if not found then
    raise exception 'Pentaksiran akhir belum disediakan.';
  end if;

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid()
    and course_id = v_course_id
  for update;

  if found then
    if v_attempt.submitted_at is not null then
      if v_attempt.grading_status = 'PENDING' then
        select count(*) into v_pending
        from public.question_keys qk
        where qk.quiz_id = v_quiz.id
          and qk.question_type = 'SUBJECTIVE'
          and not exists (
            select 1 from public.attempt_grades g
            where g.attempt_type = 'FINAL'
              and g.attempt_id = v_attempt.id
              and g.question_id = qk.question_id
          );

        return jsonb_build_object(
          'status', 'PENDING_GRADING',
          'attempt_id', v_attempt.id,
          'started_at', v_attempt.started_at,
          'submitted_at', v_attempt.submitted_at,
          'duration_seconds', v_attempt.duration_seconds,
          'score', v_attempt.score,
          'total', v_attempt.total,
          'percentage', v_attempt.percentage,
          'pending_count', v_pending
        );
      end if;

      v_rank := public.rank_for(
        v_course_id,
        v_attempt.score,
        v_attempt.duration_seconds,
        v_attempt.submitted_at
      );
      return jsonb_build_object(
        'status', 'SUBMITTED',
        'attempt_id', v_attempt.id,
        'started_at', v_attempt.started_at,
        'submitted_at', v_attempt.submitted_at,
        'duration_seconds', v_attempt.duration_seconds,
        'score', v_attempt.score,
        'total', v_attempt.total,
        'percentage', v_attempt.percentage,
        'certificate_number', v_attempt.certificate_number,
        'rank', v_rank
      );
    end if;

    return jsonb_build_object(
      'status', 'IN_PROGRESS',
      'attempt_id', v_attempt.id,
      'started_at', v_attempt.started_at,
      'total', v_attempt.total
    );
  end if;

  select coalesce(sum(points), 0) into v_total_points
  from public.question_keys where quiz_id = v_quiz.id;

  insert into public.final_assessment_attempts
    (student_id, course_id, started_at, total)
  values
    (auth.uid(), v_course_id, now(), v_total_points)
  returning * into v_attempt;

  return jsonb_build_object(
    'status', 'IN_PROGRESS',
    'attempt_id', v_attempt.id,
    'started_at', v_attempt.started_at,
    'total', v_attempt.total
  );
end;
$$;

revoke all on function public.start_final_assessment() from public;
grant execute on function public.start_final_assessment() to authenticated;

-- ---------------------------------------------------------------------------
-- 16. Hantar pentaksiran akhir — sijil selepas semakan subjektif
-- ---------------------------------------------------------------------------
create or replace function public.submit_final_assessment(p_answers jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_quiz public.course_quizzes;
  v_attempt public.final_assessment_attempts;
  v_course_id text;
  v_duration int;
  v_submitted_at timestamptz := now();
  v_config_total int;
  v_key public.question_keys;
  v_given jsonb;
  v_result jsonb;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;
  if jsonb_typeof(p_answers) <> 'object' then raise exception 'Jawapan tidak sah.'; end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed
     or v_profile.full_name is null
     or v_profile.class_name is null then
    raise exception 'Lengkapkan nama penuh dan kelas terlebih dahulu.';
  end if;

  v_course_id := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name),
    'solat-mercu-kejayaan'
  );

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid()
    and course_id = v_course_id
  for update;
  if not found then
    raise exception 'Sila mula pentaksiran terlebih dahulu.';
  end if;
  if v_attempt.submitted_at is not null then
    raise exception 'Anda sudah menjawab pentaksiran ini. Hanya satu percubaan dibenarkan.';
  end if;

  select * into v_quiz
  from public.course_quizzes
  where course_id = v_course_id and kind = 'FINAL'
  limit 1;
  if not found then
    raise exception 'Pentaksiran akhir belum disediakan.';
  end if;

  select coalesce(sum(sub_question_count), 0) into v_config_total
  from public.question_keys where quiz_id = v_quiz.id;

  if v_config_total <> v_quiz.question_count then
    raise exception 'Konfigurasi pentaksiran tidak sah.';
  end if;

  if exists (
    select 1 from public.question_keys qk
    where qk.quiz_id = v_quiz.id and not (p_answers ? qk.question_id)
  ) then
    raise exception 'Jawapan tidak lengkap.';
  end if;

  for v_key in
    select * from public.question_keys where quiz_id = v_quiz.id
  loop
    v_given := p_answers -> v_key.question_id;

    if v_key.question_type = 'MATCHING' then
      if jsonb_typeof(v_given) <> 'object' then
        raise exception 'Jawapan padanan tidak sah.';
      end if;
      if exists (
        select 1
        from jsonb_object_keys(coalesce(v_key.answer_key->'pairs', '{}'::jsonb)) k
        where not (v_given ? k)
      ) then
        raise exception 'Padankan semua pasangan.';
      end if;
    else
      if v_given is null or length(trim(coalesce(v_given #>> '{}', ''))) = 0 then
        raise exception 'Jawab semua soalan.';
      end if;
      if v_key.question_type = 'SUBJECTIVE'
         and length(trim(coalesce(v_given #>> '{}', ''))) < 3 then
        raise exception 'Jawapan subjektif terlalu pendek.';
      end if;
    end if;
  end loop;

  v_duration := greatest(0, extract(epoch from (v_submitted_at - v_attempt.started_at))::int);

  update public.final_assessment_attempts
     set submitted_at = v_submitted_at,
         duration_seconds = v_duration,
         answers = p_answers,
         grading_status = 'PENDING'
   where id = v_attempt.id;

  v_result := public.recalc_attempt_score('FINAL', v_attempt.id);

  perform public.enqueue_sheet_sync('FINAL_SUBMITTED', jsonb_build_object(
    'attempt_id', v_attempt.id,
    'student_id', auth.uid(),
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'course_id', v_course_id,
    'score', (v_result->>'score')::int,
    'total', (v_result->>'total')::int,
    'percentage', (v_result->>'percentage')::int,
    'duration_seconds', v_duration,
    'grading_status', v_result->>'grading_status',
    'pending_count', (v_result->>'pending_count')::int,
    'certificate_number', v_result->>'certificate_number',
    'rank', (v_result->>'rank')::int,
    'submitted_at', v_submitted_at
  ));

  return v_result || jsonb_build_object('duration_seconds', v_duration);
end;
$$;

revoke all on function public.submit_final_assessment(jsonb) from public;
grant execute on function public.submit_final_assessment(jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- 17. Papan ranking pelajar mengikut kursus
-- ---------------------------------------------------------------------------
drop function if exists public.get_leaderboard();

create or replace function public.get_leaderboard(p_course_id text default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_course_id text;
  v_top jsonb;
  v_me jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  v_course_id := coalesce(
    (select course_id from public.profiles where id = auth.uid()),
    'solat-mercu-kejayaan'
  );

  select coalesce(jsonb_agg(jsonb_build_object(
           'rank', t.rank,
           'student_id', t.student_id,
           'full_name', t.full_name,
           'class_name', t.class_name,
           'score', t.score,
           'total', t.total,
           'percentage', t.percentage,
           'duration_seconds', t.duration_seconds,
           'submitted_at', t.submitted_at,
           'course_id', v_course_id
         ) order by t.rank), '[]'::jsonb)
    into v_top
  from (
    select row_number() over (
             order by a.score desc, a.duration_seconds asc, a.submitted_at asc
           ) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.course_id = v_course_id
      and a.submitted_at is not null
      and a.grading_status <> 'PENDING'
    order by a.score desc, a.duration_seconds asc, a.submitted_at asc
    limit 20
  ) t;

  select jsonb_build_object(
           'rank', t.rank,
           'student_id', t.student_id,
           'full_name', t.full_name,
           'class_name', t.class_name,
           'score', t.score,
           'total', t.total,
           'percentage', t.percentage,
           'duration_seconds', t.duration_seconds,
           'submitted_at', t.submitted_at,
           'course_id', v_course_id,
           'is_me', true
         )
    into v_me
  from (
    select row_number() over (
             order by a.score desc, a.duration_seconds asc, a.submitted_at asc
           ) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.course_id = v_course_id
      and a.submitted_at is not null
      and a.grading_status <> 'PENDING'
  ) t
  where t.student_id = auth.uid();

  return jsonb_build_object('top', v_top, 'me', v_me);
end;
$$;

revoke all on function public.get_leaderboard(text) from public;
grant execute on function public.get_leaderboard(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 18. Semakan jawapan pentaksiran akhir (tersimpan)
-- ---------------------------------------------------------------------------
create or replace function public.get_final_review()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_course_id text;
  v_review jsonb;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;

  v_course_id := coalesce(
    (select course_id from public.profiles where id = auth.uid()),
    'solat-mercu-kejayaan'
  );

  select review into v_review
  from public.final_assessment_attempts
  where student_id = auth.uid()
    and course_id = v_course_id
    and submitted_at is not null;

  return coalesce(v_review, '[]'::jsonb);
end;
$$;

revoke all on function public.get_final_review() from public;
grant execute on function public.get_final_review() to authenticated;

-- ---------------------------------------------------------------------------
-- 19. Sijil pelajar mengikut kursus
-- ---------------------------------------------------------------------------
create or replace function public.get_my_certificate()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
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
  )
  from public.certificates c
  join public.courses co on co.id = c.course_id
  where c.student_id = auth.uid()
    and c.course_id = coalesce(
      (select course_id from public.profiles where id = auth.uid()),
      'solat-mercu-kejayaan'
    );
$$;

revoke all on function public.get_my_certificate() from public;
grant execute on function public.get_my_certificate() to authenticated;

create or replace function public.verify_certificate(p_number text)
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(
    (select jsonb_build_object(
       'valid', true,
       'certificate_number', c.certificate_number,
       'student_name', coalesce(c.student_name, p.full_name),
       'class_name', coalesce(c.class_name, p.class_name),
       'issued_at', c.issued_at,
       'score', c.score,
       'total', c.total,
       'duration_seconds', c.duration_seconds,
       'course_id', c.course_id,
       'course_title', co.title,
       'course_subtitle', co.subtitle
     )
     from public.certificates c
     join public.profiles p on p.id = c.student_id
     join public.courses co on co.id = c.course_id
     where c.certificate_number = upper(trim(p_number))),
    jsonb_build_object('valid', false)
  );
$$;

revoke all on function public.verify_certificate(text) from public;
grant execute on function public.verify_certificate(text) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- 20. Statistik admin/guru mengikut skop kelas + kursus
-- ---------------------------------------------------------------------------
create or replace function public.admin_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_result jsonb;
begin
  v_scope := public.staff_class_scope();

  select jsonb_build_object(
    'students', (
      select count(*)
      from public.profiles p
      where p.role = 'STUDENT'
        and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    ),
    'completed_profiles', (
      select count(*)
      from public.profiles p
      where p.role = 'STUDENT'
        and p.profile_completed = true
        and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    ),
    'final_submitted', (
      select count(*)
      from public.final_assessment_attempts fa
      join public.profiles p on p.id = fa.student_id
      where fa.submitted_at is not null
        and p.role = 'STUDENT'
        and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    ),
    'certificates', (
      select count(*)
      from public.certificates c
      join public.profiles p on p.id = c.student_id
      where p.role = 'STUDENT'
        and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    ),
    'pending_grading', (
      (
        select count(*)
        from public.quiz_attempts qa
        join public.profiles p on p.id = qa.student_id
        where qa.grading_status = 'PENDING'
          and p.role = 'STUDENT'
          and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
      ) + (
        select count(*)
        from public.final_assessment_attempts fa
        join public.profiles p on p.id = fa.student_id
        where fa.grading_status = 'PENDING'
          and fa.submitted_at is not null
          and p.role = 'STUDENT'
          and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
      )
    ),
    'modules', (select count(*) from public.course_lessons),
    'courses', (select count(*) from public.courses),
    'average_progress', coalesce((
      select round(avg(
               case when s.course_total = 0 then 0
                    else s.completed_count * 100.0 / s.course_total
               end
             ))::int
      from (
        select p.id,
               (select count(*) from public.course_lessons cl
                where cl.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')) as course_total,
               (select count(*)
                from public.lesson_progress lp
                join public.course_lessons cl on cl.id = lp.lesson_id
                where lp.student_id = p.id
                  and lp.completed = true
                  and cl.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')) as completed_count
        from public.profiles p
        where p.role = 'STUDENT'
          and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
      ) s
    ), 0),
    'by_course', coalesce((
      select jsonb_agg(jsonb_build_object(
               'course_id', c.id,
               'course_title', c.title,
               'students', (
                 select count(*) from public.profiles p
                 where p.role = 'STUDENT'
                   and coalesce(p.course_id, 'solat-mercu-kejayaan') = c.id
                   and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
               ),
               'certificates', (
                 select count(*) from public.certificates cert
                 join public.profiles p on p.id = cert.student_id
                 where cert.course_id = c.id
                   and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
               )
             ) order by c.id)
      from public.courses c
    ), '[]'::jsonb)
  ) into v_result;

  return v_result;
end;
$$;

revoke all on function public.admin_stats() from public;
grant execute on function public.admin_stats() to authenticated;

-- ---------------------------------------------------------------------------
-- 21. Senarai pelajar (kursus dikesan daripada kelas)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_students()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_result jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', p.id,
           'email', p.email,
           'full_name', p.full_name,
           'class_name', p.class_name,
           'course_id', coalesce(p.course_id, 'solat-mercu-kejayaan'),
           'course_title', co.title,
           'profile_completed', p.profile_completed,
           'created_at', p.created_at,
           'completed_lessons', coalesce(lp.cnt, 0),
           'total_lessons', (
             select count(*) from public.course_lessons cl
             where cl.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')
           ),
           'final_score', fa.score,
           'final_total', fa.total,
           'final_duration', fa.duration_seconds,
           'final_submitted_at', fa.submitted_at,
           'final_grading_status', fa.grading_status,
           'certificate_number', c.certificate_number
         ) order by p.created_at desc), '[]'::jsonb)
    into v_result
  from public.profiles p
  join public.courses co on co.id = coalesce(p.course_id, 'solat-mercu-kejayaan')
  left join (
    select lp.student_id, cl.course_id,
           count(*) filter (where lp.completed = true) as cnt
    from public.lesson_progress lp
    join public.course_lessons cl on cl.id = lp.lesson_id
    group by lp.student_id, cl.course_id
  ) lp on lp.student_id = p.id
      and lp.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')
  left join public.final_assessment_attempts fa
    on fa.student_id = p.id
   and fa.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')
   and fa.submitted_at is not null
  left join public.certificates c
    on c.student_id = p.id
   and c.course_id = coalesce(p.course_id, 'solat-mercu-kejayaan')
  where p.role = 'STUDENT'
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return v_result;
end;
$$;

revoke all on function public.admin_list_students() from public;
grant execute on function public.admin_list_students() to authenticated;

-- ---------------------------------------------------------------------------
-- 22. Butiran pelajar
-- ---------------------------------------------------------------------------
create or replace function public.admin_student_detail(p_student_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_profile public.profiles;
  v_course_id text;
  v_lessons jsonb;
  v_attempts jsonb;
  v_final jsonb;
  v_cert jsonb;
  v_quiz public.course_quizzes;
begin
  v_scope := public.staff_class_scope();

  select * into v_profile
  from public.profiles
  where id = p_student_id and role = 'STUDENT';

  if not found then raise exception 'Pelajar tidak dijumpai.'; end if;

  if v_scope is not null and (
    v_profile.class_name is null
    or not (public.normalize_class_name(v_profile.class_name) = any(v_scope))
  ) then
    raise exception 'Pelajar ini bukan dalam kelas anda.';
  end if;

  v_course_id := coalesce(
    v_profile.course_id,
    public.course_id_for_class(v_profile.class_name),
    'solat-mercu-kejayaan'
  );

  select coalesce(jsonb_agg(jsonb_build_object(
           'lesson_id', cl.id,
           'title', cl.title,
           'order', cl."order",
           'total_slides', cl.total_slides,
           'slides_viewed', coalesce(lp.slides_viewed, 0),
           'percentage', case when cl.total_slides = 0 then 0
                              else round(coalesce(lp.slides_viewed, 0)::numeric / cl.total_slides * 100)::int end,
           'completed', coalesce(lp.completed, false),
           'completed_at', lp.completed_at
         ) order by cl."order"), '[]'::jsonb)
    into v_lessons
  from public.course_lessons cl
  left join public.lesson_progress lp
    on lp.lesson_id = cl.id and lp.student_id = p_student_id
  where cl.course_id = v_course_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qa.id,
           'quiz_id', qa.quiz_id,
           'quiz_title', q.title,
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'grading_status', qa.grading_status,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = qa.quiz_id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'QUIZ'
                   and g.attempt_id = qa.id
                   and g.question_id = qk.question_id
               )
           ),
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_attempts
  from public.quiz_attempts qa
  left join public.course_quizzes q on q.id = qa.quiz_id
  where qa.student_id = p_student_id;

  select * into v_quiz
  from public.course_quizzes
  where course_id = v_course_id and kind = 'FINAL'
  limit 1;

  select jsonb_build_object(
           'started_at', fa.started_at,
           'submitted_at', fa.submitted_at,
           'duration_seconds', fa.duration_seconds,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'grading_status', fa.grading_status,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = v_quiz.id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'FINAL'
                   and g.attempt_id = fa.id
                   and g.question_id = qk.question_id
               )
           ),
           'certificate_number', fa.certificate_number,
           'rank', case
             when fa.submitted_at is not null and fa.grading_status <> 'PENDING'
             then public.rank_for(v_course_id, fa.score, fa.duration_seconds, fa.submitted_at)
             else null
           end
         )
    into v_final
  from public.final_assessment_attempts fa
  where fa.student_id = p_student_id
    and fa.course_id = v_course_id;

  select jsonb_build_object(
           'certificate_number', c.certificate_number,
           'student_name', c.student_name,
           'class_name', c.class_name,
           'issued_at', c.issued_at,
           'score', c.score,
           'total', c.total,
           'duration_seconds', c.duration_seconds
         )
    into v_cert
  from public.certificates c
  where c.student_id = p_student_id
    and c.course_id = v_course_id;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
      'course_id', v_course_id,
      'profile_completed', v_profile.profile_completed,
      'created_at', v_profile.created_at
    ),
    'lessons', v_lessons,
    'attempts', v_attempts,
    'final', v_final,
    'certificate', v_cert
  );
end;
$$;

revoke all on function public.admin_student_detail(uuid) from public;
grant execute on function public.admin_student_detail(uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 23. Senarai percubaan (termasuk status semakan)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_attempts()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_modules jsonb;
  v_finals jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qa.id,
           'student_id', qa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'email', p.email,
           'course_id', q.course_id,
           'course_title', co.title,
           'quiz_id', qa.quiz_id,
           'quiz_title', coalesce(q.title, qa.quiz_id),
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'grading_status', qa.grading_status,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = qa.quiz_id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'QUIZ'
                   and g.attempt_id = qa.id
                   and g.question_id = qk.question_id
               )
           ),
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_modules
  from public.quiz_attempts qa
  join public.profiles p on p.id = qa.student_id
  left join public.course_quizzes q on q.id = qa.quiz_id
  left join public.courses co on co.id = q.course_id
  where v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope);

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', fa.id,
           'student_id', fa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'email', p.email,
           'course_id', fa.course_id,
           'course_title', co.title,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'duration_seconds', fa.duration_seconds,
           'grading_status', fa.grading_status,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = fq.id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'FINAL'
                   and g.attempt_id = fa.id
                   and g.question_id = qk.question_id
               )
           ),
           'certificate_number', fa.certificate_number,
           'submitted_at', fa.submitted_at
         ) order by fa.submitted_at desc), '[]'::jsonb)
    into v_finals
  from public.final_assessment_attempts fa
  join public.profiles p on p.id = fa.student_id
  join public.courses co on co.id = fa.course_id
  left join public.course_quizzes fq
    on fq.course_id = fa.course_id and fq.kind = 'FINAL'
  where fa.submitted_at is not null
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return jsonb_build_object('module_attempts', v_modules, 'final_attempts', v_finals);
end;
$$;

revoke all on function public.admin_list_attempts() from public;
grant execute on function public.admin_list_attempts() to authenticated;

-- ---------------------------------------------------------------------------
-- 24. Senarai sijil
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_certificates()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_result jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'certificate_number', c.certificate_number,
           'student_id', c.student_id,
           'student_name', coalesce(c.student_name, p.full_name),
           'class_name', coalesce(c.class_name, p.class_name),
           'email', p.email,
           'issued_at', c.issued_at,
           'score', c.score,
           'total', c.total,
           'duration_seconds', c.duration_seconds,
           'course_id', c.course_id,
           'course_title', co.title
         ) order by c.issued_at desc), '[]'::jsonb)
    into v_result
  from public.certificates c
  join public.profiles p on p.id = c.student_id
  join public.courses co on co.id = c.course_id
  where v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope);

  return v_result;
end;
$$;

revoke all on function public.admin_list_certificates() from public;
grant execute on function public.admin_list_certificates() to authenticated;

-- ---------------------------------------------------------------------------
-- 25. Ranking admin (mengikut kursus)
-- ---------------------------------------------------------------------------
drop function if exists public.admin_leaderboard();

create or replace function public.admin_leaderboard(p_course_id text default null)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_result jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'rank', t.rank,
           'student_id', t.student_id,
           'full_name', t.full_name,
           'class_name', t.class_name,
           'score', t.score,
           'total', t.total,
           'percentage', t.percentage,
           'duration_seconds', t.duration_seconds,
           'submitted_at', t.submitted_at,
           'course_id', t.course_id,
           'course_title', t.course_title
         ) order by t.course_title, t.rank), '[]'::jsonb)
    into v_result
  from (
    select row_number() over (
             partition by a.course_id
             order by a.score desc, a.duration_seconds asc, a.submitted_at asc
           ) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at,
           a.course_id, co.title as course_title
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    join public.courses co on co.id = a.course_id
    where a.submitted_at is not null
      and a.grading_status <> 'PENDING'
      and (p_course_id is null or a.course_id = p_course_id)
      and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
  ) t;

  return v_result;
end;
$$;

revoke all on function public.admin_leaderboard(text) from public;
grant execute on function public.admin_leaderboard(text) to authenticated;

-- ---------------------------------------------------------------------------
-- 26. Semakan guru: senarai menunggu
-- ---------------------------------------------------------------------------
create or replace function public.staff_pending_grading()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_modules jsonb;
  v_finals jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'attempt_type', 'QUIZ',
           'attempt_id', qa.id,
           'student_id', qa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'course_id', q.course_id,
           'course_title', co.title,
           'quiz_id', qa.quiz_id,
           'quiz_title', q.title,
           'submitted_at', qa.completed_at,
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = qa.quiz_id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'QUIZ'
                   and g.attempt_id = qa.id
                   and g.question_id = qk.question_id
               )
           )
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_modules
  from public.quiz_attempts qa
  join public.profiles p on p.id = qa.student_id
  join public.course_quizzes q on q.id = qa.quiz_id
  join public.courses co on co.id = q.course_id
  where qa.grading_status = 'PENDING'
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  select coalesce(jsonb_agg(jsonb_build_object(
           'attempt_type', 'FINAL',
           'attempt_id', fa.id,
           'student_id', fa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'course_id', fa.course_id,
           'course_title', co.title,
           'quiz_id', fq.id,
           'quiz_title', fq.title,
           'submitted_at', fa.submitted_at,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'pending_count', (
             select count(*) from public.question_keys qk
             where qk.quiz_id = fq.id
               and qk.question_type = 'SUBJECTIVE'
               and not exists (
                 select 1 from public.attempt_grades g
                 where g.attempt_type = 'FINAL'
                   and g.attempt_id = fa.id
                   and g.question_id = qk.question_id
               )
           )
         ) order by fa.submitted_at desc), '[]'::jsonb)
    into v_finals
  from public.final_assessment_attempts fa
  join public.profiles p on p.id = fa.student_id
  join public.courses co on co.id = fa.course_id
  join public.course_quizzes fq
    on fq.course_id = fa.course_id and fq.kind = 'FINAL'
  where fa.grading_status = 'PENDING'
    and fa.submitted_at is not null
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return jsonb_build_object('module_attempts', v_modules, 'final_attempts', v_finals);
end;
$$;

revoke all on function public.staff_pending_grading() from public;
grant execute on function public.staff_pending_grading() to authenticated;

-- ---------------------------------------------------------------------------
-- 27. Semakan guru: butiran percubaan
-- ---------------------------------------------------------------------------
create or replace function public.staff_attempt_detail(
  p_attempt_type text,
  p_attempt_id uuid
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_student_id uuid;
  v_student_name text;
  v_class_name text;
  v_course_id text;
  v_course_title text;
  v_quiz_id text;
  v_quiz_title text;
  v_submitted_at timestamptz;
  v_score int;
  v_total int;
  v_percentage int;
  v_grading_status text;
  v_answers jsonb;
  v_questions jsonb;
begin
  v_scope := public.staff_class_scope();

  if p_attempt_type = 'QUIZ' then
    select qa.student_id, p.full_name, p.class_name, q.course_id, co.title,
           qa.quiz_id, q.title, qa.completed_at, qa.score, qa.total,
           qa.percentage, qa.grading_status, qa.answers
      into v_student_id, v_student_name, v_class_name, v_course_id, v_course_title,
           v_quiz_id, v_quiz_title, v_submitted_at, v_score, v_total,
           v_percentage, v_grading_status, v_answers
    from public.quiz_attempts qa
    join public.profiles p on p.id = qa.student_id
    join public.course_quizzes q on q.id = qa.quiz_id
    join public.courses co on co.id = q.course_id
    where qa.id = p_attempt_id;
    if not found then raise exception 'Percubaan kuiz tidak dijumpai.'; end if;
  elsif p_attempt_type = 'FINAL' then
    select fa.student_id, p.full_name, p.class_name, fa.course_id, co.title,
           fq.id, fq.title, fa.submitted_at, fa.score, fa.total,
           fa.percentage, fa.grading_status, fa.answers
      into v_student_id, v_student_name, v_class_name, v_course_id, v_course_title,
           v_quiz_id, v_quiz_title, v_submitted_at, v_score, v_total,
           v_percentage, v_grading_status, v_answers
    from public.final_assessment_attempts fa
    join public.profiles p on p.id = fa.student_id
    join public.courses co on co.id = fa.course_id
    join public.course_quizzes fq
      on fq.course_id = fa.course_id and fq.kind = 'FINAL'
    where fa.id = p_attempt_id;
    if not found then raise exception 'Percubaan pentaksiran tidak dijumpai.'; end if;
  else
    raise exception 'Jenis percubaan tidak sah.';
  end if;

  if v_scope is not null and (
    v_class_name is null
    or not (public.normalize_class_name(v_class_name) = any(v_scope))
  ) then
    raise exception 'Pelajar ini bukan dalam kelas anda.';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'question', qk.question_text,
           'type', qk.question_type,
           'max_points', qk.points,
           'answer', coalesce(v_answers->>qk.question_id, ''),
           'rubric', qk.answer_key->'rubric',
           'model_answer', qk.model_answer,
           'awarded_points', g.awarded_points,
           'feedback', coalesce(g.feedback, ''),
           'graded', g.id is not null
         ) order by qk.question_id), '[]'::jsonb)
    into v_questions
  from public.question_keys qk
  left join public.attempt_grades g
    on g.attempt_type = p_attempt_type
   and g.attempt_id = p_attempt_id
   and g.question_id = qk.question_id
  where qk.quiz_id = v_quiz_id
    and qk.question_type = 'SUBJECTIVE';

  return jsonb_build_object(
    'attempt_type', p_attempt_type,
    'attempt_id', p_attempt_id,
    'student_id', v_student_id,
    'student_name', v_student_name,
    'class_name', v_class_name,
    'course_id', v_course_id,
    'course_title', v_course_title,
    'quiz_id', v_quiz_id,
    'quiz_title', v_quiz_title,
    'submitted_at', v_submitted_at,
    'score', v_score,
    'total', v_total,
    'percentage', v_percentage,
    'grading_status', v_grading_status,
    'questions', v_questions
  );
end;
$$;

revoke all on function public.staff_attempt_detail(text, uuid) from public;
grant execute on function public.staff_attempt_detail(text, uuid) to authenticated;

-- ---------------------------------------------------------------------------
-- 28. Semakan guru: simpan markah satu soalan subjektif
-- ---------------------------------------------------------------------------
create or replace function public.staff_grade_question(
  p_attempt_type text,
  p_attempt_id uuid,
  p_question_id text,
  p_awarded_points int,
  p_feedback text
)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_student_id uuid;
  v_class_name text;
  v_quiz_id text;
  v_key public.question_keys;
  v_result jsonb;
begin
  v_scope := public.staff_class_scope();

  if p_attempt_type = 'QUIZ' then
    select qa.student_id, p.class_name, qa.quiz_id
      into v_student_id, v_class_name, v_quiz_id
    from public.quiz_attempts qa
    join public.profiles p on p.id = qa.student_id
    where qa.id = p_attempt_id;
    if not found then raise exception 'Percubaan kuiz tidak dijumpai.'; end if;
  elsif p_attempt_type = 'FINAL' then
    select fa.student_id, p.class_name, fq.id
      into v_student_id, v_class_name, v_quiz_id
    from public.final_assessment_attempts fa
    join public.profiles p on p.id = fa.student_id
    join public.course_quizzes fq
      on fq.course_id = fa.course_id and fq.kind = 'FINAL'
    where fa.id = p_attempt_id;
    if not found then raise exception 'Percubaan pentaksiran tidak dijumpai.'; end if;
  else
    raise exception 'Jenis percubaan tidak sah.';
  end if;

  if v_scope is not null and (
    v_class_name is null
    or not (public.normalize_class_name(v_class_name) = any(v_scope))
  ) then
    raise exception 'Pelajar ini bukan dalam kelas anda.';
  end if;

  select * into v_key
  from public.question_keys
  where question_id = p_question_id
    and quiz_id = v_quiz_id;

  if not found or v_key.question_type <> 'SUBJECTIVE' then
    raise exception 'Soalan subjektif tidak dijumpai.';
  end if;

  if p_awarded_points < 0 or p_awarded_points > v_key.points then
    raise exception 'Markah mesti antara 0 dan %.', v_key.points;
  end if;

  insert into public.attempt_grades
    (attempt_type, attempt_id, question_id, awarded_points, feedback, graded_by, graded_at)
  values
    (p_attempt_type, p_attempt_id, p_question_id, p_awarded_points, coalesce(p_feedback, ''), auth.uid(), now())
  on conflict (attempt_type, attempt_id, question_id) do update set
    awarded_points = excluded.awarded_points,
    feedback = excluded.feedback,
    graded_by = excluded.graded_by,
    graded_at = excluded.graded_at;

  v_result := public.recalc_attempt_score(p_attempt_type, p_attempt_id);
  return v_result;
end;
$$;

revoke all on function public.staff_grade_question(text, uuid, text, int, text) from public;
grant execute on function public.staff_grade_question(text, uuid, text, int, text) to authenticated;

-- ---------------------------------------------------------------------------
-- 29. Had akses jadual baharu
-- ---------------------------------------------------------------------------
grant select on public.courses to anon, authenticated;
revoke insert, update, delete on public.courses from anon, authenticated;

alter table public.courses enable row level security;
drop policy if exists courses_read on public.courses;
create policy courses_read on public.courses
  for select to anon, authenticated using (true);

