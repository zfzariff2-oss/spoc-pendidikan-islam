-- ============================================================
-- SPOC Pendidikan Islam — SETUP LENGKAP (Tingkatan 1 + Tingkatan 2)
-- Tampal keseluruhan fail ini dalam Supabase SQL Editor, kemudian Run.
-- Urutan: skema → RPC → guru/kelas → kunci modul → multi-kursus → seed T1 → seed T2
--         → analisis → urutan kursus (009) → seed Islam Agama Fitrah (010).
-- ============================================================

-- ============================================================================
-- SPOC Solat Mercu Kejayaan — Skema Supabase
-- Jalankan di Supabase SQL Editor (sekali sahaja).
-- ============================================================================

create extension if not exists pgcrypto;
create extension if not exists pg_net with schema extensions;

-- ---------------------------------------------------------------------------
-- Profil pengguna (lanjutan auth.users)
-- ---------------------------------------------------------------------------
create table if not exists public.profiles (
  id uuid primary key references auth.users(id) on delete cascade,
  email text not null unique,
  full_name text,
  class_name text,
  role text not null default 'STUDENT' check (role in ('STUDENT', 'ADMIN')),
  profile_completed boolean not null default false,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now()
);

create or replace function public.is_admin()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'ADMIN'
  );
$$;

revoke all on function public.is_admin() from public;
grant execute on function public.is_admin() to authenticated;

-- Cipta profil automatik untuk setiap pengguna auth baharu.
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(coalesce(new.email, ''));
  v_admin boolean := (v_email = 'zfzariff2@gmail.com');
  v_name text := nullif(trim(coalesce(new.raw_user_meta_data->>'full_name', '')), '');
begin
  insert into public.profiles (id, email, role, profile_completed, full_name)
  values (
    new.id,
    v_email,
    case when v_admin then 'ADMIN' else 'STUDENT' end,
    v_admin,
    case when v_admin then coalesce(v_name, 'PENTADBIR') else v_name end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- Backfill pengguna auth yang sudah wujud sebelum trigger dicipta.
insert into public.profiles (id, email, role, profile_completed, full_name)
select
  u.id,
  lower(u.email),
  case when lower(u.email) = 'zfzariff2@gmail.com' then 'ADMIN' else 'STUDENT' end,
  case when lower(u.email) = 'zfzariff2@gmail.com' then true else false end,
  case
    when lower(u.email) = 'zfzariff2@gmail.com' then coalesce(nullif(trim(u.raw_user_meta_data->>'full_name'), ''), 'PENTADBIR')
    else nullif(trim(u.raw_user_meta_data->>'full_name'), '')
  end
from auth.users u
where u.email is not null
on conflict (id) do nothing;

-- Pastikan akaun admin sentiasa mempunyai peranan ADMIN, walaupun profil
-- telah wujud sebelum trigger dicipta.
update public.profiles
   set role = 'ADMIN',
       profile_completed = true,
       full_name = coalesce(full_name, 'PENTADBIR'),
       updated_at = now()
 where lower(email) = 'zfzariff2@gmail.com';

-- ---------------------------------------------------------------------------
-- Metadata kursus (diselaraskan dengan kandungan frontend)
-- ---------------------------------------------------------------------------
create table if not exists public.course_lessons (
  id text primary key,
  title text not null,
  "order" int not null,
  total_slides int not null,
  quiz_id text not null,
  slide_ids text[] not null default '{}'
);

create table if not exists public.course_quizzes (
  id text primary key,
  lesson_id text references public.course_lessons(id) on delete cascade,
  title text not null,
  kind text not null check (kind in ('MODULE', 'FINAL')),
  passing_score int not null default 80,
  question_count int not null
);

-- Kunci jawapan — TIDAK boleh dibaca pelajar.
create table if not exists public.question_keys (
  question_id text primary key,
  quiz_id text not null,
  quiz_kind text not null check (quiz_kind in ('MODULE', 'FINAL')),
  correct_answer text not null check (correct_answer in ('A', 'B', 'C', 'D')),
  points int not null default 1,
  explanation text not null default ''
);

-- ---------------------------------------------------------------------------
-- Kemajuan pelajar
-- ---------------------------------------------------------------------------
create table if not exists public.slide_progress (
  student_id uuid not null references public.profiles(id) on delete cascade,
  lesson_id text not null,
  slide_id text not null,
  viewed_at timestamptz not null default now(),
  primary key (student_id, slide_id)
);

create table if not exists public.lesson_progress (
  student_id uuid not null references public.profiles(id) on delete cascade,
  lesson_id text not null,
  slides_viewed int not null default 0,
  total_slides int not null default 0,
  completed boolean not null default false,
  completed_at timestamptz,
  updated_at timestamptz not null default now(),
  primary key (student_id, lesson_id)
);

create table if not exists public.quiz_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null references public.profiles(id) on delete cascade,
  quiz_id text not null,
  score int not null,
  total int not null,
  percentage int not null,
  passed boolean not null,
  answers jsonb not null default '{}'::jsonb,
  completed_at timestamptz not null default now()
);

create table if not exists public.final_assessment_attempts (
  id uuid primary key default gen_random_uuid(),
  student_id uuid not null unique references public.profiles(id) on delete cascade,
  started_at timestamptz not null default now(),
  submitted_at timestamptz,
  duration_seconds int,
  score int,
  total int not null default 20,
  percentage int,
  answers jsonb,
  certificate_number text,
  created_at timestamptz not null default now()
);

create sequence if not exists public.certificate_seq start 1;

create table if not exists public.certificates (
  id uuid primary key default gen_random_uuid(),
  certificate_number text not null unique,
  student_id uuid not null unique references public.profiles(id) on delete cascade,
  student_name text,
  class_name text,
  issued_at timestamptz not null default now(),
  score int,
  total int,
  duration_seconds int
);

alter table public.certificates add column if not exists student_name text;
alter table public.certificates add column if not exists class_name text;

-- ---------------------------------------------------------------------------
-- Sync Google Sheets
-- ---------------------------------------------------------------------------
create table if not exists public.sheet_sync_queue (
  id uuid primary key default gen_random_uuid(),
  event_type text not null,
  payload jsonb not null,
  status text not null default 'PENDING' check (status in ('PENDING', 'SENT', 'FAILED')),
  attempts int not null default 0,
  last_error text,
  created_at timestamptz not null default now(),
  sent_at timestamptz
);

create table if not exists public.app_settings (
  key text primary key,
  value text not null default ''
);

insert into public.app_settings (key, value)
values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '')
on conflict (key) do nothing;

-- ---------------------------------------------------------------------------
-- Indeks
-- ---------------------------------------------------------------------------
create index if not exists idx_quiz_attempts_student on public.quiz_attempts(student_id, quiz_id);
create index if not exists idx_lesson_progress_student on public.lesson_progress(student_id);
create index if not exists idx_slide_progress_student on public.slide_progress(student_id, lesson_id);
create index if not exists idx_final_ranking on public.final_assessment_attempts(submitted_at, score desc, duration_seconds asc);
create index if not exists idx_sheet_queue_status on public.sheet_sync_queue(status, created_at);

-- ---------------------------------------------------------------------------
-- RLS
-- ---------------------------------------------------------------------------
alter table public.profiles enable row level security;
alter table public.course_lessons enable row level security;
alter table public.course_quizzes enable row level security;
alter table public.question_keys enable row level security;
alter table public.slide_progress enable row level security;
alter table public.lesson_progress enable row level security;
alter table public.quiz_attempts enable row level security;
alter table public.final_assessment_attempts enable row level security;
alter table public.certificates enable row level security;
alter table public.sheet_sync_queue enable row level security;
alter table public.app_settings enable row level security;

-- Profil
drop policy if exists profiles_select_own on public.profiles;
create policy profiles_select_own on public.profiles
  for select to authenticated using (auth.uid() = id);

drop policy if exists profiles_select_admin on public.profiles;
create policy profiles_select_admin on public.profiles
  for select to authenticated using (public.is_admin());

-- Kandungan metadata (boleh dibaca semua)
drop policy if exists course_lessons_read on public.course_lessons;
create policy course_lessons_read on public.course_lessons
  for select to anon, authenticated using (true);

drop policy if exists course_quizzes_read on public.course_quizzes;
create policy course_quizzes_read on public.course_quizzes
  for select to anon, authenticated using (true);

-- Data pelajar: baca sendiri; admin baca semua.
drop policy if exists slide_progress_select_own on public.slide_progress;
create policy slide_progress_select_own on public.slide_progress
  for select to authenticated using (auth.uid() = student_id);

drop policy if exists slide_progress_select_admin on public.slide_progress;
create policy slide_progress_select_admin on public.slide_progress
  for select to authenticated using (public.is_admin());

drop policy if exists lesson_progress_select_own on public.lesson_progress;
create policy lesson_progress_select_own on public.lesson_progress
  for select to authenticated using (auth.uid() = student_id);

drop policy if exists lesson_progress_select_admin on public.lesson_progress;
create policy lesson_progress_select_admin on public.lesson_progress
  for select to authenticated using (public.is_admin());

drop policy if exists quiz_attempts_select_own on public.quiz_attempts;
create policy quiz_attempts_select_own on public.quiz_attempts
  for select to authenticated using (auth.uid() = student_id);

drop policy if exists quiz_attempts_select_admin on public.quiz_attempts;
create policy quiz_attempts_select_admin on public.quiz_attempts
  for select to authenticated using (public.is_admin());

drop policy if exists final_attempts_select_own on public.final_assessment_attempts;
create policy final_attempts_select_own on public.final_assessment_attempts
  for select to authenticated using (auth.uid() = student_id);

drop policy if exists final_attempts_select_admin on public.final_assessment_attempts;
create policy final_attempts_select_admin on public.final_assessment_attempts
  for select to authenticated using (public.is_admin());

drop policy if exists certificates_select_own on public.certificates;
create policy certificates_select_own on public.certificates
  for select to authenticated using (auth.uid() = student_id);

drop policy if exists certificates_select_admin on public.certificates;
create policy certificates_select_admin on public.certificates
  for select to authenticated using (public.is_admin());

drop policy if exists sheet_queue_admin on public.sheet_sync_queue;
create policy sheet_queue_admin on public.sheet_sync_queue
  for select to authenticated using (public.is_admin());

-- Tiada polisi untuk question_keys / app_settings — hanya RPC security definer.

-- ---------------------------------------------------------------------------
-- Grants
-- ---------------------------------------------------------------------------
revoke all on public.question_keys from anon, authenticated;
revoke all on public.app_settings from anon, authenticated;
revoke all on public.sheet_sync_queue from anon, authenticated;

grant select on public.course_lessons to anon, authenticated;
grant select on public.course_quizzes to anon, authenticated;
grant select on public.profiles to authenticated;
grant select on public.slide_progress to authenticated;
grant select on public.lesson_progress to authenticated;
grant select on public.quiz_attempts to authenticated;
grant select on public.final_assessment_attempts to authenticated;
grant select on public.certificates to authenticated;
grant select on public.sheet_sync_queue to authenticated;

-- Pelajar tidak boleh insert/update/delete terus; semua melalui RPC.
revoke insert, update, delete on public.profiles from anon, authenticated;
revoke insert, update, delete on public.slide_progress from anon, authenticated;
revoke insert, update, delete on public.lesson_progress from anon, authenticated;
revoke insert, update, delete on public.quiz_attempts from anon, authenticated;
revoke insert, update, delete on public.final_assessment_attempts from anon, authenticated;
revoke insert, update, delete on public.certificates from anon, authenticated;
revoke insert, update, delete on public.sheet_sync_queue from anon, authenticated;
revoke insert, update, delete on public.course_lessons from anon, authenticated;
revoke insert, update, delete on public.course_quizzes from anon, authenticated;


-- ============================================================================
-- SPOC Solat Mercu Kejayaan — RPC & logik server
-- Jalankan selepas 001_schema.sql.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Helper: kira semula kemajuan satu modul
-- ---------------------------------------------------------------------------
create or replace function public.recalc_lesson_progress(p_student_id uuid, p_lesson_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_total int;
  v_quiz_id text;
  v_viewed int;
  v_passed boolean;
  v_completed boolean;
begin
  select total_slides, quiz_id into v_total, v_quiz_id
  from public.course_lessons where id = p_lesson_id;
  if not found then
    raise exception 'Modul tidak dijumpai.';
  end if;

  select count(*) into v_viewed
  from public.slide_progress
  where student_id = p_student_id and lesson_id = p_lesson_id;

  select exists(
    select 1 from public.quiz_attempts
    where student_id = p_student_id and quiz_id = v_quiz_id and passed = true
  ) into v_passed;

  v_completed := (v_viewed >= v_total and v_passed);

  insert into public.lesson_progress
    (student_id, lesson_id, slides_viewed, total_slides, completed, completed_at, updated_at)
  values
    (p_student_id, p_lesson_id, v_viewed, v_total, v_completed,
     case when v_completed then now() else null end, now())
  on conflict (student_id, lesson_id) do update set
    slides_viewed = excluded.slides_viewed,
    total_slides = excluded.total_slides,
    completed = excluded.completed,
    completed_at = case
      when excluded.completed then coalesce(lesson_progress.completed_at, now())
      else null
    end,
    updated_at = now();

  return jsonb_build_object(
    'lesson_id', p_lesson_id,
    'slides_viewed', v_viewed,
    'total_slides', v_total,
    'quiz_passed', v_passed,
    'completed', v_completed
  );
end;
$$;

revoke all on function public.recalc_lesson_progress(uuid, text) from public;

-- ---------------------------------------------------------------------------
-- Helper: semua modul selesai?
-- ---------------------------------------------------------------------------
create or replace function public.has_completed_all_modules(p_student_id uuid)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select not exists (
    select 1
    from public.course_lessons cl
    left join public.lesson_progress lp
      on lp.lesson_id = cl.id and lp.student_id = p_student_id and lp.completed = true
    where lp.lesson_id is null
  )
  and exists (select 1 from public.course_lessons);
$$;

revoke all on function public.has_completed_all_modules(uuid) from public;

-- ---------------------------------------------------------------------------
-- Helper: ranking
-- ---------------------------------------------------------------------------
create or replace function public.rank_for(p_score int, p_duration int, p_submitted_at timestamptz)
returns int
language sql
stable
security definer
set search_path = public
as $$
  select count(*)::int + 1
  from public.final_assessment_attempts a
  where a.submitted_at is not null
    and (
      a.score > p_score
      or (a.score = p_score and a.duration_seconds < p_duration)
      or (a.score = p_score and a.duration_seconds = p_duration and a.submitted_at < p_submitted_at)
    );
$$;

revoke all on function public.rank_for(int, int, timestamptz) from public;

-- ---------------------------------------------------------------------------
-- Helper: nombor sijil
-- ---------------------------------------------------------------------------
create or replace function public.next_certificate_number()
returns text
language sql
security definer
set search_path = public
as $$
  select 'SMK-' || to_char(now(), 'YYYY') || '-' ||
         lpad(nextval('public.certificate_seq')::text, 5, '0');
$$;

revoke all on function public.next_certificate_number() from public;

-- ---------------------------------------------------------------------------
-- Lengkapkan profil
-- ---------------------------------------------------------------------------
create or replace function public.complete_profile(p_full_name text, p_class_name text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := trim(coalesce(p_full_name, ''));
  v_class text := trim(coalesce(p_class_name, ''));
  v_profile public.profiles;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat. Sila log masuk semula.';
  end if;

  if length(v_name) < 3
     or v_name !~ '^[A-Za-zÀ-ÖØ-öø-ÿ'' .-]+$'
     or array_length(regexp_split_to_array(v_name, '\s+'), 1) < 2 then
    raise exception 'Sila masukkan nama penuh (contoh: Ahmad bin Abdullah).';
  end if;

  if length(v_class) < 2 or length(v_class) > 30
     or v_class !~ '^[A-Za-z0-9][A-Za-z0-9 .''-]*$' then
    raise exception 'Sila masukkan kelas yang sah (contoh: 1 Amanah).';
  end if;

  update public.profiles
     set full_name = v_name,
         class_name = v_class,
         profile_completed = true,
         updated_at = now()
   where id = auth.uid()
   returning * into v_profile;

  perform public.enqueue_sheet_sync('PROFILE_UPDATED', jsonb_build_object(
    'student_id', v_profile.id,
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'profile_completed', v_profile.profile_completed,
    'updated_at', now()
  ));

  return jsonb_build_object(
    'id', v_profile.id,
    'email', v_profile.email,
    'full_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'role', v_profile.role,
    'profile_completed', v_profile.profile_completed
  );
end;
$$;

revoke all on function public.complete_profile(text, text) from public;
grant execute on function public.complete_profile(text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Tanda slaid dilihat
-- ---------------------------------------------------------------------------
create or replace function public.mark_slide_viewed(p_lesson_id text, p_slide_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lesson public.course_lessons;
  v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_lesson from public.course_lessons where id = p_lesson_id;
  if not found then
    raise exception 'Modul tidak dijumpai.';
  end if;
  if not (p_slide_id = any(v_lesson.slide_ids)) then
    raise exception 'Slaid tidak sah.';
  end if;

  insert into public.slide_progress (student_id, lesson_id, slide_id, viewed_at)
  values (auth.uid(), p_lesson_id, p_slide_id, now())
  on conflict (student_id, slide_id) do nothing;

  v_result := public.recalc_lesson_progress(auth.uid(), p_lesson_id);
  return v_result;
end;
$$;

revoke all on function public.mark_slide_viewed(text, text) from public;
grant execute on function public.mark_slide_viewed(text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Dashboard pelajar
-- ---------------------------------------------------------------------------
create or replace function public.get_dashboard()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_lessons jsonb;
  v_total_lessons int;
  v_completed_lessons int;
  v_course_pct int;
  v_attempt public.final_assessment_attempts;
  v_final jsonb;
  v_cert jsonb;
  v_all_complete boolean;
  v_rank int;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then
    raise exception 'Profil tidak dijumpai.';
  end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'lesson_id', t.id,
           'title', t.title,
           'order', t."order",
           'total_slides', t.total_slides,
           'slides_viewed', t.slides_viewed,
           'percentage', t.percentage,
           'quiz_passed', t.quiz_passed,
           'completed', t.completed
         ) order by t."order"), '[]'::jsonb)
    into v_lessons
  from (
    select cl.id, cl.title, cl."order", cl.total_slides,
           coalesce(lp.slides_viewed, 0) as slides_viewed,
           case when cl.total_slides = 0 then 0
                else round(coalesce(lp.slides_viewed, 0)::numeric / cl.total_slides * 100)::int
           end as percentage,
           exists(
             select 1 from public.quiz_attempts qa
             where qa.student_id = auth.uid() and qa.quiz_id = cl.quiz_id and qa.passed = true
           ) as quiz_passed,
           coalesce(lp.completed, false) as completed
    from public.course_lessons cl
    left join public.lesson_progress lp
      on lp.lesson_id = cl.id and lp.student_id = auth.uid()
  ) t;

  select count(*) into v_total_lessons from public.course_lessons;
  select count(*) into v_completed_lessons
  from public.lesson_progress
  where student_id = auth.uid() and completed = true;
  v_course_pct := case when v_total_lessons = 0 then 0
                       else round(v_completed_lessons::numeric / v_total_lessons * 100)::int end;

  v_all_complete := public.has_completed_all_modules(auth.uid());

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid();

  if v_attempt.id is null then
    if v_all_complete then
      v_final := jsonb_build_object('status', 'READY');
    else
      v_final := jsonb_build_object('status', 'LOCKED', 'locked_reason', 'Selesaikan semua modul dahulu.');
    end if;
  elsif v_attempt.submitted_at is not null then
    v_rank := public.rank_for(v_attempt.score, v_attempt.duration_seconds, v_attempt.submitted_at);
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
  where c.student_id = auth.uid();

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
      'role', v_profile.role,
      'profile_completed', v_profile.profile_completed,
      'created_at', v_profile.created_at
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
-- Hantar kuiz modul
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
  v_score int;
  v_total int;
  v_pct int;
  v_passed boolean;
  v_attempt_id uuid;
  v_review jsonb;
  v_progress jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;
  if jsonb_typeof(p_answers) <> 'object' then
    raise exception 'Jawapan tidak sah.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed then raise exception 'Lengkapkan profil terlebih dahulu.'; end if;

  select * into v_quiz from public.course_quizzes where id = p_quiz_id;
  if not found or v_quiz.kind <> 'MODULE' then
    raise exception 'Kuiz tidak dijumpai.';
  end if;

  if (select count(*) from jsonb_object_keys(p_answers)) <> v_quiz.question_count then
    raise exception 'Jawab semua % soalan.', v_quiz.question_count;
  end if;
  if exists (
    select 1 from public.question_keys qk
    where qk.quiz_id = p_quiz_id and not (p_answers ? qk.question_id)
  ) then
    raise exception 'Jawapan tidak lengkap.';
  end if;

  select coalesce(sum(qk.points) filter (where p_answers->>qk.question_id = qk.correct_answer), 0),
         coalesce(sum(qk.points), 0)
    into v_score, v_total
  from public.question_keys qk
  where qk.quiz_id = p_quiz_id;

  if v_total <= 0 then raise exception 'Kuiz belum mempunyai soalan.'; end if;
  v_pct := round(v_score::numeric / v_total * 100)::int;
  v_passed := v_pct >= v_quiz.passing_score;

  insert into public.quiz_attempts
    (student_id, quiz_id, score, total, percentage, passed, answers, completed_at)
  values
    (auth.uid(), p_quiz_id, v_score, v_total, v_pct, v_passed, p_answers, now())
  returning id into v_attempt_id;

  v_progress := public.recalc_lesson_progress(auth.uid(), v_quiz.lesson_id);

  select jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'correct_answer', qk.correct_answer,
           'explanation', qk.explanation,
           'given', coalesce(p_answers->>qk.question_id, ''),
           'is_correct', (p_answers->>qk.question_id = qk.correct_answer)
         ) order by qk.question_id)
    into v_review
  from public.question_keys qk
  where qk.quiz_id = p_quiz_id;

  perform public.enqueue_sheet_sync('QUIZ_ATTEMPT', jsonb_build_object(
    'attempt_id', v_attempt_id,
    'student_id', auth.uid(),
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'quiz_id', p_quiz_id,
    'quiz_title', v_quiz.title,
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'passed', v_passed,
    'completed_at', now()
  ));

  return jsonb_build_object(
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'passed', v_passed,
    'passing_score', v_quiz.passing_score,
    'review', coalesce(v_review, '[]'::jsonb),
    'lesson_completed', coalesce((v_progress->>'completed')::boolean, false)
  );
end;
$$;

revoke all on function public.submit_quiz(text, jsonb) from public;
grant execute on function public.submit_quiz(text, jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- Mula / sambung pentaksiran akhir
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
  v_rank int;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed or v_profile.full_name is null or v_profile.class_name is null then
    raise exception 'Lengkapkan nama penuh dan kelas terlebih dahulu.';
  end if;

  if not public.has_completed_all_modules(auth.uid()) then
    raise exception 'Selesaikan semua modul dahulu sebelum pentaksiran akhir.';
  end if;

  select * into v_quiz from public.course_quizzes where kind = 'FINAL' limit 1;
  if not found then raise exception 'Pentaksiran akhir belum disediakan.'; end if;

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid()
  for update;

  if found then
    if v_attempt.submitted_at is not null then
      v_rank := public.rank_for(v_attempt.score, v_attempt.duration_seconds, v_attempt.submitted_at);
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

  insert into public.final_assessment_attempts (student_id, started_at, total)
  values (auth.uid(), now(), v_quiz.question_count)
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
-- Hantar pentaksiran akhir (SATU percubaan; sijil tanpa kira markah)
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
  v_score int;
  v_total int;
  v_pct int;
  v_duration int;
  v_submitted_at timestamptz := now();
  v_cert text;
  v_rank int;
  v_review jsonb;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;
  if jsonb_typeof(p_answers) <> 'object' then raise exception 'Jawapan tidak sah.'; end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed or v_profile.full_name is null or v_profile.class_name is null then
    raise exception 'Lengkapkan nama penuh dan kelas terlebih dahulu.';
  end if;

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid()
  for update;
  if not found then raise exception 'Sila mula pentaksiran terlebih dahulu.'; end if;
  if v_attempt.submitted_at is not null then
    raise exception 'Anda sudah menjawab pentaksiran ini. Hanya satu percubaan dibenarkan.';
  end if;

  select * into v_quiz from public.course_quizzes where kind = 'FINAL' limit 1;
  if not found then raise exception 'Pentaksiran akhir belum disediakan.'; end if;

  if (select count(*) from jsonb_object_keys(p_answers)) <> v_quiz.question_count then
    raise exception 'Jawab semua % soalan.', v_quiz.question_count;
  end if;
  if exists (
    select 1 from public.question_keys qk
    where qk.quiz_id = v_quiz.id and not (p_answers ? qk.question_id)
  ) then
    raise exception 'Jawapan tidak lengkap.';
  end if;

  select coalesce(sum(qk.points) filter (where p_answers->>qk.question_id = qk.correct_answer), 0),
         coalesce(sum(qk.points), 0)
    into v_score, v_total
  from public.question_keys qk
  where qk.quiz_id = v_quiz.id;

  if v_total <= 0 then raise exception 'Pentaksiran belum mempunyai soalan.'; end if;
  v_pct := round(v_score::numeric / v_total * 100)::int;
  v_duration := greatest(0, extract(epoch from (v_submitted_at - v_attempt.started_at))::int);

  update public.final_assessment_attempts
     set submitted_at = v_submitted_at,
         duration_seconds = v_duration,
         score = v_score,
         total = v_total,
         percentage = v_pct,
         answers = p_answers
   where id = v_attempt.id;

  insert into public.certificates
    (certificate_number, student_id, student_name, class_name, issued_at, score, total, duration_seconds)
  values
    (public.next_certificate_number(), auth.uid(), v_profile.full_name, v_profile.class_name, v_submitted_at, v_score, v_total, v_duration)
  on conflict (student_id) do nothing;

  select certificate_number into v_cert
  from public.certificates
  where student_id = auth.uid();

  update public.final_assessment_attempts
     set certificate_number = v_cert
   where id = v_attempt.id;

  v_rank := public.rank_for(v_score, v_duration, v_submitted_at);

  select jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'correct_answer', qk.correct_answer,
           'explanation', qk.explanation,
           'given', coalesce(p_answers->>qk.question_id, ''),
           'is_correct', (p_answers->>qk.question_id = qk.correct_answer)
         ) order by qk.question_id)
    into v_review
  from public.question_keys qk
  where qk.quiz_id = v_quiz.id;

  perform public.enqueue_sheet_sync('FINAL_SUBMITTED', jsonb_build_object(
    'attempt_id', v_attempt.id,
    'student_id', auth.uid(),
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'duration_seconds', v_duration,
    'certificate_number', v_cert,
    'rank', v_rank,
    'submitted_at', v_submitted_at
  ));

  return jsonb_build_object(
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'duration_seconds', v_duration,
    'certificate_number', v_cert,
    'rank', v_rank,
    'review', coalesce(v_review, '[]'::jsonb)
  );
end;
$$;

revoke all on function public.submit_final_assessment(jsonb) from public;
grant execute on function public.submit_final_assessment(jsonb) to authenticated;

-- ---------------------------------------------------------------------------
-- Papan ranking
-- ---------------------------------------------------------------------------
create or replace function public.get_leaderboard()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_top jsonb;
  v_me jsonb;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'rank', t.rank,
           'student_id', t.student_id,
           'full_name', t.full_name,
           'class_name', t.class_name,
           'score', t.score,
           'total', t.total,
           'percentage', t.percentage,
           'duration_seconds', t.duration_seconds,
           'submitted_at', t.submitted_at
         ) order by t.rank), '[]'::jsonb)
    into v_top
  from (
    select row_number() over (order by a.score desc, a.duration_seconds asc, a.submitted_at asc) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.submitted_at is not null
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
           'is_me', true
         )
    into v_me
  from (
    select row_number() over (order by a.score desc, a.duration_seconds asc, a.submitted_at asc) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.submitted_at is not null
  ) t
  where t.student_id = auth.uid();

  return jsonb_build_object('top', v_top, 'me', v_me);
end;
$$;

revoke all on function public.get_leaderboard() from public;
grant execute on function public.get_leaderboard() to authenticated;

-- ---------------------------------------------------------------------------
-- Semakan jawapan pentaksiran akhir (selepas hantar)
-- ---------------------------------------------------------------------------
create or replace function public.get_final_review()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_quiz public.course_quizzes;
  v_answers jsonb;
  v_review jsonb;
begin
  if auth.uid() is null then raise exception 'Sesi tamat.'; end if;

  select * into v_quiz from public.course_quizzes where kind = 'FINAL' limit 1;
  if not found then return '[]'::jsonb; end if;

  select answers into v_answers
  from public.final_assessment_attempts
  where student_id = auth.uid() and submitted_at is not null;

  if v_answers is null then return '[]'::jsonb; end if;

  select jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'correct_answer', qk.correct_answer,
           'explanation', qk.explanation,
           'given', coalesce(v_answers->>qk.question_id, ''),
           'is_correct', (v_answers->>qk.question_id = qk.correct_answer)
         ) order by qk.question_id)
    into v_review
  from public.question_keys qk
  where qk.quiz_id = v_quiz.id;

  return coalesce(v_review, '[]'::jsonb);
end;
$$;

revoke all on function public.get_final_review() from public;
grant execute on function public.get_final_review() to authenticated;

-- ---------------------------------------------------------------------------
-- Sijil
-- ---------------------------------------------------------------------------
create or replace function public.get_my_certificate()
returns jsonb
language sql
stable
security definer
set search_path = public
as $$
  select jsonb_build_object(
    'certificate_number', certificate_number,
    'student_name', student_name,
    'class_name', class_name,
    'issued_at', issued_at,
    'score', score,
    'total', total,
    'duration_seconds', duration_seconds
  )
  from public.certificates
  where student_id = auth.uid();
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
       'duration_seconds', c.duration_seconds
     )
     from public.certificates c
     join public.profiles p on p.id = c.student_id
     where c.certificate_number = upper(trim(p_number))),
    jsonb_build_object('valid', false)
  );
$$;

revoke all on function public.verify_certificate(text) from public;
grant execute on function public.verify_certificate(text) to anon, authenticated;

-- ---------------------------------------------------------------------------
-- Admin
-- ---------------------------------------------------------------------------
create or replace function public.admin_stats()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select jsonb_build_object(
    'students', (select count(*) from public.profiles where role = 'STUDENT'),
    'completed_profiles', (select count(*) from public.profiles where role = 'STUDENT' and profile_completed = true),
    'final_submitted', (select count(*) from public.final_assessment_attempts where submitted_at is not null),
    'certificates', (select count(*) from public.certificates),
    'average_progress', coalesce((
      select round(avg(coalesce(lp.cnt, 0)) * 100.0 / nullif((select count(*) from public.course_lessons), 0))::int
      from public.profiles p
      left join (
        select student_id, count(*) filter (where completed = true) as cnt
        from public.lesson_progress group by student_id
      ) lp on lp.student_id = p.id
      where p.role = 'STUDENT'
    ), 0)
  ) into v_result;

  return v_result;
end;
$$;

revoke all on function public.admin_stats() from public;
grant execute on function public.admin_stats() to authenticated;

create or replace function public.admin_list_students()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', p.id,
           'email', p.email,
           'full_name', p.full_name,
           'class_name', p.class_name,
           'profile_completed', p.profile_completed,
           'created_at', p.created_at,
           'completed_lessons', coalesce(lp.cnt, 0),
           'total_lessons', (select count(*) from public.course_lessons),
           'final_score', fa.score,
           'final_total', fa.total,
           'final_duration', fa.duration_seconds,
           'final_submitted_at', fa.submitted_at,
           'certificate_number', c.certificate_number
         ) order by p.created_at desc), '[]'::jsonb)
    into v_result
  from public.profiles p
  left join (
    select student_id, count(*) filter (where completed = true) as cnt
    from public.lesson_progress group by student_id
  ) lp on lp.student_id = p.id
  left join public.final_assessment_attempts fa
    on fa.student_id = p.id and fa.submitted_at is not null
  left join public.certificates c on c.student_id = p.id
  where p.role = 'STUDENT';

  return v_result;
end;
$$;

revoke all on function public.admin_list_students() from public;
grant execute on function public.admin_list_students() to authenticated;

create or replace function public.admin_student_detail(p_student_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_lessons jsonb;
  v_attempts jsonb;
  v_final jsonb;
  v_cert jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select * into v_profile from public.profiles where id = p_student_id and role = 'STUDENT';
  if not found then raise exception 'Pelajar tidak dijumpai.'; end if;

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
    on lp.lesson_id = cl.id and lp.student_id = p_student_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qa.id,
           'quiz_id', qa.quiz_id,
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_attempts
  from public.quiz_attempts qa
  where qa.student_id = p_student_id;

  select jsonb_build_object(
           'started_at', fa.started_at,
           'submitted_at', fa.submitted_at,
           'duration_seconds', fa.duration_seconds,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'certificate_number', fa.certificate_number,
           'rank', case when fa.submitted_at is not null
                        then public.rank_for(fa.score, fa.duration_seconds, fa.submitted_at)
                        else null end
         )
    into v_final
  from public.final_assessment_attempts fa
  where fa.student_id = p_student_id;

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
  where c.student_id = p_student_id;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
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

create or replace function public.admin_list_attempts()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_modules jsonb;
  v_finals jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qa.id,
           'student_id', qa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'email', p.email,
           'quiz_id', qa.quiz_id,
           'quiz_title', coalesce(q.title, qa.quiz_id),
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_modules
  from public.quiz_attempts qa
  join public.profiles p on p.id = qa.student_id
  left join public.course_quizzes q on q.id = qa.quiz_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', fa.id,
           'student_id', fa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'email', p.email,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'duration_seconds', fa.duration_seconds,
           'certificate_number', fa.certificate_number,
           'submitted_at', fa.submitted_at
         ) order by fa.submitted_at desc), '[]'::jsonb)
    into v_finals
  from public.final_assessment_attempts fa
  join public.profiles p on p.id = fa.student_id
  where fa.submitted_at is not null;

  return jsonb_build_object('module_attempts', v_modules, 'final_attempts', v_finals);
end;
$$;

revoke all on function public.admin_list_attempts() from public;
grant execute on function public.admin_list_attempts() to authenticated;

create or replace function public.admin_list_certificates()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'certificate_number', c.certificate_number,
           'student_id', c.student_id,
           'student_name', coalesce(c.student_name, p.full_name),
           'class_name', coalesce(c.class_name, p.class_name),
           'email', p.email,
           'issued_at', c.issued_at,
           'score', c.score,
           'total', c.total,
           'duration_seconds', c.duration_seconds
         ) order by c.issued_at desc), '[]'::jsonb)
    into v_result
  from public.certificates c
  join public.profiles p on p.id = c.student_id;

  return v_result;
end;
$$;

revoke all on function public.admin_list_certificates() from public;
grant execute on function public.admin_list_certificates() to authenticated;

create or replace function public.admin_leaderboard()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'rank', t.rank,
           'student_id', t.student_id,
           'full_name', t.full_name,
           'class_name', t.class_name,
           'score', t.score,
           'total', t.total,
           'percentage', t.percentage,
           'duration_seconds', t.duration_seconds,
           'submitted_at', t.submitted_at
         ) order by t.rank), '[]'::jsonb)
    into v_result
  from (
    select row_number() over (order by a.score desc, a.duration_seconds asc, a.submitted_at asc) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.submitted_at is not null
    order by a.score desc, a.duration_seconds asc, a.submitted_at asc
  ) t;

  return v_result;
end;
$$;

revoke all on function public.admin_leaderboard() from public;
grant execute on function public.admin_leaderboard() to authenticated;

-- ---------------------------------------------------------------------------
-- Tetapan & sync Google Sheets
-- ---------------------------------------------------------------------------
create or replace function public.get_sheet_settings()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_url text;
  v_secret text;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;
  select value into v_url from public.app_settings where key = 'sheet_webhook_url';
  select value into v_secret from public.app_settings where key = 'sheet_webhook_secret';
  return jsonb_build_object('url', coalesce(v_url, ''), 'has_secret', coalesce(length(v_secret), 0) > 0);
end;
$$;

revoke all on function public.get_sheet_settings() from public;
grant execute on function public.get_sheet_settings() to authenticated;

create or replace function public.set_sheet_webhook(p_url text, p_secret text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  insert into public.app_settings (key, value)
  values ('sheet_webhook_url', trim(coalesce(p_url, '')))
  on conflict (key) do update set value = excluded.value;

  if p_secret is not null then
    insert into public.app_settings (key, value)
    values ('sheet_webhook_secret', p_secret)
    on conflict (key) do update set value = excluded.value;
  end if;

  return jsonb_build_object('ok', true);
end;
$$;

revoke all on function public.set_sheet_webhook(text, text) from public;
grant execute on function public.set_sheet_webhook(text, text) to authenticated;

create or replace function public.enqueue_sheet_sync(p_event text, p_payload jsonb)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_id uuid;
  v_url text;
  v_secret text;
begin
  insert into public.sheet_sync_queue (event_type, payload)
  values (p_event, p_payload)
  returning id into v_id;

  select value into v_url from public.app_settings where key = 'sheet_webhook_url';
  select value into v_secret from public.app_settings where key = 'sheet_webhook_secret';

  if v_url is null or v_url = '' then
    return jsonb_build_object('ok', false, 'error', 'URL webhook Google Sheets belum ditetapkan.');
  end if;

  begin
    perform net.http_post(
      url := v_url,
      body := jsonb_build_object('secret', coalesce(v_secret, ''), 'event', p_event, 'payload', p_payload),
      headers := jsonb_build_object('Content-Type', 'application/json'),
      timeout_milliseconds := 15000
    );
    update public.sheet_sync_queue
       set status = 'SENT', sent_at = now(), attempts = attempts + 1
     where id = v_id;
    return jsonb_build_object('ok', true);
  exception when others then
    update public.sheet_sync_queue
       set status = 'FAILED', attempts = attempts + 1, last_error = sqlerrm
     where id = v_id;
    return jsonb_build_object('ok', false, 'error', sqlerrm);
  end;
end;
$$;

revoke all on function public.enqueue_sheet_sync(text, jsonb) from public, anon, authenticated;

create or replace function public.sync_all_sheets()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_students jsonb;
  v_attempts jsonb;
  v_certs jsonb;
  v_ranking jsonb;
  v_url text;
  v_status jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  v_students := public.admin_list_students();
  v_attempts := public.admin_list_attempts();
  v_certs := public.admin_list_certificates();
  v_ranking := public.admin_leaderboard();

  select value into v_url from public.app_settings where key = 'sheet_webhook_url';
  if v_url is null or v_url = '' then
    raise exception 'URL webhook Google Sheets belum ditetapkan.';
  end if;

  v_status := public.enqueue_sheet_sync('FULL_SYNC', jsonb_build_object(
    'students', v_students,
    'module_attempts', v_attempts->'module_attempts',
    'final_attempts', v_attempts->'final_attempts',
    'certificates', v_certs,
    'ranking', v_ranking,
    'generated_at', now()
  ));

  return v_status;
end;
$$;

revoke all on function public.sync_all_sheets() from public;
grant execute on function public.sync_all_sheets() to authenticated;


-- ============================================================================
-- SPOC Solat Mercu Kejayaan — Guru Kelas & senarai kelas tetap
-- Jalankan selepas 001_schema.sql, 002_rpc.sql dan 003_seed.sql.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Kelas yang dibenarkan
-- ---------------------------------------------------------------------------
create or replace function public.normalize_class_name(p_class text)
returns text
language sql
immutable
as $$
  select upper(regexp_replace(trim(coalesce(p_class, '')), '\s+', ' ', 'g'));
$$;

create or replace function public.is_valid_class(p_class text)
returns boolean
language sql
immutable
as $$
  select public.normalize_class_name(p_class) = any (array[
    '1 AMANAH',
    '1 BUDIMAN',
    '1 CEKAL',
    '1 DAMAI',
    '1 EHSAN',
    '1 FIKRAH',
    '1 GIGIH',
    '1 JUJUR',
    '1 IKHLAS',
    '1 KUKUH',
    '1 MURNI'
  ]::text[]);
$$;

revoke all on function public.normalize_class_name(text) from public;
revoke all on function public.is_valid_class(text) from public;
grant execute on function public.normalize_class_name(text) to authenticated;
grant execute on function public.is_valid_class(text) to authenticated;

-- Normalkan kelas sedia ada yang sepadan (cth. "1 Amanah" → "1 AMANAH").
update public.profiles
   set class_name = public.normalize_class_name(class_name),
       updated_at = now()
 where class_name is not null
   and public.is_valid_class(class_name)
   and class_name is distinct from public.normalize_class_name(class_name);

-- ---------------------------------------------------------------------------
-- Peranan guru
-- ---------------------------------------------------------------------------
alter table public.profiles drop constraint if exists profiles_role_check;
alter table public.profiles
  add constraint profiles_role_check check (role in ('STUDENT', 'ADMIN', 'TEACHER'));

create table if not exists public.teacher_assignments (
  email text not null,
  class_name text not null,
  created_at timestamptz not null default now(),
  updated_at timestamptz not null default now(),
  primary key (email, class_name)
);

update public.teacher_assignments
   set email = lower(trim(email))
 where email <> lower(trim(email));

create index if not exists idx_teacher_assignments_class
  on public.teacher_assignments(class_name);

alter table public.teacher_assignments enable row level security;

drop policy if exists teacher_assignments_select_own on public.teacher_assignments;
create policy teacher_assignments_select_own on public.teacher_assignments
  for select to authenticated using (
    lower(email) = lower(coalesce(auth.jwt() ->> 'email', ''))
  );

revoke all on public.teacher_assignments from anon, authenticated;
grant select on public.teacher_assignments to authenticated;

create or replace function public.is_teacher()
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  select exists (
    select 1 from public.profiles
    where id = auth.uid() and role = 'TEACHER'
  );
$$;

create or replace function public.current_teacher_classes()
returns text[]
language sql
stable
security definer
set search_path = public
as $$
  select coalesce(array_agg(distinct ta.class_name order by ta.class_name), '{}'::text[])
  from public.profiles p
  join public.teacher_assignments ta on lower(ta.email) = lower(p.email)
  where p.id = auth.uid() and p.role = 'TEACHER';
$$;

revoke all on function public.is_teacher() from public;
revoke all on function public.current_teacher_classes() from public;
grant execute on function public.is_teacher() to authenticated;
grant execute on function public.current_teacher_classes() to authenticated;

-- Skop kelas untuk staf:
--   ADMIN   → null (semua kelas)
--   TEACHER → senarai kelas yang ditetapkan
--   lain    → ralat
create or replace function public.staff_class_scope()
returns text[]
language plpgsql
stable
security definer
set search_path = public
as $$
declare
  v_role text;
  v_classes text[];
begin
  select role into v_role from public.profiles where id = auth.uid();

  if v_role = 'ADMIN' then
    return null;
  end if;

  if v_role = 'TEACHER' then
    v_classes := public.current_teacher_classes();
    if coalesce(array_length(v_classes, 1), 0) = 0 then
      raise exception 'Kelas guru belum ditetapkan.';
    end if;
    return v_classes;
  end if;

  raise exception 'Tiada kebenaran.';
end;
$$;

revoke all on function public.staff_class_scope() from public;
grant execute on function public.staff_class_scope() to authenticated;

-- ---------------------------------------------------------------------------
-- Profil automatik: kenal guru berdasarkan emel yang didaftarkan admin
-- ---------------------------------------------------------------------------
create or replace function public.handle_new_user()
returns trigger
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(coalesce(new.email, ''));
  v_admin boolean := (v_email = 'zfzariff2@gmail.com');
  v_teacher boolean := false;
  v_name text := nullif(trim(coalesce(new.raw_user_meta_data->>'full_name', '')), '');
begin
  select exists (
    select 1 from public.teacher_assignments ta where lower(ta.email) = v_email
  ) into v_teacher;

  insert into public.profiles (id, email, role, profile_completed, full_name)
  values (
    new.id,
    v_email,
    case when v_admin then 'ADMIN' when v_teacher then 'TEACHER' else 'STUDENT' end,
    v_admin or v_teacher,
    case when v_admin then coalesce(v_name, 'PENTADBIR') else v_name end
  )
  on conflict (id) do nothing;
  return new;
end;
$$;

drop trigger if exists on_auth_user_created on auth.users;
create trigger on_auth_user_created
after insert on auth.users
for each row execute function public.handle_new_user();

-- ---------------------------------------------------------------------------
-- Lengkapkan profil pelajar: kelas wajib daripada senarai
-- ---------------------------------------------------------------------------
create or replace function public.complete_profile(p_full_name text, p_class_name text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_name text := trim(coalesce(p_full_name, ''));
  v_class text := public.normalize_class_name(p_class_name);
  v_profile public.profiles;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat. Sila log masuk semula.';
  end if;

  if not exists (
    select 1 from public.profiles where id = auth.uid() and role = 'STUDENT'
  ) then
    raise exception 'Akaun ini bukan akaun pelajar.';
  end if;

  if length(v_name) < 3
     or v_name !~ '^[A-Za-zÀ-ÖØ-öø-ÿ'' .-]+$'
     or array_length(regexp_split_to_array(v_name, '\s+'), 1) < 2 then
    raise exception 'Sila masukkan nama penuh (contoh: Ahmad bin Abdullah).';
  end if;

  if not public.is_valid_class(v_class) then
    raise exception 'Sila pilih kelas daripada senarai yang disediakan.';
  end if;

  update public.profiles
     set full_name = v_name,
         class_name = v_class,
         profile_completed = true,
         updated_at = now()
   where id = auth.uid() and role = 'STUDENT'
   returning * into v_profile;

  perform public.enqueue_sheet_sync('PROFILE_UPDATED', jsonb_build_object(
    'student_id', v_profile.id,
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'profile_completed', v_profile.profile_completed,
    'updated_at', now()
  ));

  return jsonb_build_object(
    'id', v_profile.id,
    'email', v_profile.email,
    'full_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'role', v_profile.role,
    'profile_completed', v_profile.profile_completed
  );
end;
$$;

revoke all on function public.complete_profile(text, text) from public;
grant execute on function public.complete_profile(text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Pengurusan guru (admin sahaja)
-- ---------------------------------------------------------------------------
create or replace function public.admin_list_teachers()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_result jsonb;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  select coalesce(jsonb_agg(jsonb_build_object(
           'email', s.email,
           'full_name', s.full_name,
           'status', s.status,
           'classes', s.classes,
           'created_at', s.created_at,
           'updated_at', s.updated_at
         ) order by s.email), '[]'::jsonb)
    into v_result
  from (
    select ta.email,
           p.full_name,
           case
             when p.id is null then 'MENUNGGU'
             when p.role = 'TEACHER' then 'AKTIF'
             else 'PERLU_SEMAK'
           end as status,
           jsonb_agg(ta.class_name order by ta.class_name) as classes,
           min(ta.created_at) as created_at,
           max(ta.updated_at) as updated_at
    from public.teacher_assignments ta
    left join public.profiles p on lower(p.email) = lower(ta.email)
    group by ta.email, p.id, p.full_name, p.role
  ) s;

  return v_result;
end;
$$;

revoke all on function public.admin_list_teachers() from public;
grant execute on function public.admin_list_teachers() to authenticated;

create or replace function public.admin_set_teacher_classes(p_email text, p_classes text[])
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(trim(coalesce(p_email, '')));
  v_classes text[];
  v_class text;
  v_profile public.profiles;
  v_profile_exists boolean := false;
  v_was_student boolean := false;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  if v_email !~ '^[A-Za-z0-9._%+-]+@[A-Za-z0-9.-]+\.[A-Za-z]{2,}$' then
    raise exception 'Alamat emel tidak sah.';
  end if;

  if v_email = 'zfzariff2@gmail.com' then
    raise exception 'Akaun pentadbir tidak boleh dijadikan guru.';
  end if;

  if p_classes is null or coalesce(array_length(p_classes, 1), 0) = 0 then
    raise exception 'Pilih sekurang-kurangnya satu kelas.';
  end if;

  select array_agg(c order by c)
    into v_classes
  from (
    select distinct public.normalize_class_name(x) as c
    from unnest(p_classes) as x
    where public.normalize_class_name(x) <> ''
  ) s;

  if v_classes is null or array_length(v_classes, 1) = 0 then
    raise exception 'Pilih sekurang-kurangnya satu kelas.';
  end if;

  foreach v_class in array v_classes loop
    if not public.is_valid_class(v_class) then
      raise exception 'Kelas tidak sah: %', v_class;
    end if;
  end loop;

  select * into v_profile from public.profiles where lower(email) = v_email;
  v_profile_exists := found;

  if v_profile_exists then
    if v_profile.role = 'ADMIN' then
      raise exception 'Akaun pentadbir tidak boleh dijadikan guru.';
    end if;
    v_was_student := v_profile.role = 'STUDENT';
  end if;

  delete from public.teacher_assignments ta
   where lower(ta.email) = v_email
     and not (ta.class_name = any(v_classes));

  insert into public.teacher_assignments (email, class_name)
  select v_email, c from unnest(v_classes) as c
  on conflict (email, class_name) do update
    set updated_at = now();

  if v_profile_exists then
    update public.profiles
       set role = 'TEACHER',
           profile_completed = true,
           updated_at = now()
     where id = v_profile.id;
  end if;

  return jsonb_build_object(
    'email', v_email,
    'classes', to_jsonb(v_classes),
    'profile_exists', v_profile_exists,
    'was_student', v_was_student
  );
end;
$$;

revoke all on function public.admin_set_teacher_classes(text, text[]) from public;
grant execute on function public.admin_set_teacher_classes(text, text[]) to authenticated;

create or replace function public.admin_remove_teacher(p_email text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_email text := lower(trim(coalesce(p_email, '')));
  v_profile public.profiles;
begin
  if not public.is_admin() then raise exception 'Tiada kebenaran.'; end if;

  if v_email = '' then
    raise exception 'Emel guru diperlukan.';
  end if;

  delete from public.teacher_assignments ta where lower(ta.email) = v_email;

  select * into v_profile from public.profiles where lower(email) = v_email;
  if found and v_profile.role = 'TEACHER' then
    update public.profiles
       set role = 'STUDENT',
           profile_completed = false,
           updated_at = now()
     where id = v_profile.id;
  end if;

  return jsonb_build_object('email', v_email, 'removed', true);
end;
$$;

revoke all on function public.admin_remove_teacher(text) from public;
grant execute on function public.admin_remove_teacher(text) to authenticated;

-- ---------------------------------------------------------------------------
-- RPC admin sedia ada — ditapis mengikut skop guru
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
    'average_progress', coalesce((
      select round(avg(coalesce(lp.cnt, 0)) * 100.0 / nullif((select count(*) from public.course_lessons), 0))::int
      from public.profiles p
      left join (
        select student_id, count(*) filter (where completed = true) as cnt
        from public.lesson_progress group by student_id
      ) lp on lp.student_id = p.id
      where p.role = 'STUDENT'
        and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    ), 0)
  ) into v_result;

  return v_result;
end;
$$;

revoke all on function public.admin_stats() from public;
grant execute on function public.admin_stats() to authenticated;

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
           'profile_completed', p.profile_completed,
           'created_at', p.created_at,
           'completed_lessons', coalesce(lp.cnt, 0),
           'total_lessons', (select count(*) from public.course_lessons),
           'final_score', fa.score,
           'final_total', fa.total,
           'final_duration', fa.duration_seconds,
           'final_submitted_at', fa.submitted_at,
           'certificate_number', c.certificate_number
         ) order by p.created_at desc), '[]'::jsonb)
    into v_result
  from public.profiles p
  left join (
    select student_id, count(*) filter (where completed = true) as cnt
    from public.lesson_progress group by student_id
  ) lp on lp.student_id = p.id
  left join public.final_assessment_attempts fa
    on fa.student_id = p.id and fa.submitted_at is not null
  left join public.certificates c on c.student_id = p.id
  where p.role = 'STUDENT'
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return v_result;
end;
$$;

revoke all on function public.admin_list_students() from public;
grant execute on function public.admin_list_students() to authenticated;

create or replace function public.admin_student_detail(p_student_id uuid)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_profile public.profiles;
  v_lessons jsonb;
  v_attempts jsonb;
  v_final jsonb;
  v_cert jsonb;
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
    on lp.lesson_id = cl.id and lp.student_id = p_student_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', qa.id,
           'quiz_id', qa.quiz_id,
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_attempts
  from public.quiz_attempts qa
  where qa.student_id = p_student_id;

  select jsonb_build_object(
           'started_at', fa.started_at,
           'submitted_at', fa.submitted_at,
           'duration_seconds', fa.duration_seconds,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'certificate_number', fa.certificate_number,
           'rank', case when fa.submitted_at is not null
                        then public.rank_for(fa.score, fa.duration_seconds, fa.submitted_at)
                        else null end
         )
    into v_final
  from public.final_assessment_attempts fa
  where fa.student_id = p_student_id;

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
  where c.student_id = p_student_id;

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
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
           'quiz_id', qa.quiz_id,
           'quiz_title', coalesce(q.title, qa.quiz_id),
           'score', qa.score,
           'total', qa.total,
           'percentage', qa.percentage,
           'passed', qa.passed,
           'completed_at', qa.completed_at
         ) order by qa.completed_at desc), '[]'::jsonb)
    into v_modules
  from public.quiz_attempts qa
  join public.profiles p on p.id = qa.student_id
  left join public.course_quizzes q on q.id = qa.quiz_id
  where v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope);

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', fa.id,
           'student_id', fa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'email', p.email,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'duration_seconds', fa.duration_seconds,
           'certificate_number', fa.certificate_number,
           'submitted_at', fa.submitted_at
         ) order by fa.submitted_at desc), '[]'::jsonb)
    into v_finals
  from public.final_assessment_attempts fa
  join public.profiles p on p.id = fa.student_id
  where fa.submitted_at is not null
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return jsonb_build_object('module_attempts', v_modules, 'final_attempts', v_finals);
end;
$$;

revoke all on function public.admin_list_attempts() from public;
grant execute on function public.admin_list_attempts() to authenticated;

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
           'duration_seconds', c.duration_seconds
         ) order by c.issued_at desc), '[]'::jsonb)
    into v_result
  from public.certificates c
  join public.profiles p on p.id = c.student_id
  where v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope);

  return v_result;
end;
$$;

revoke all on function public.admin_list_certificates() from public;
grant execute on function public.admin_list_certificates() to authenticated;

create or replace function public.admin_leaderboard()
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
           'submitted_at', t.submitted_at
         ) order by t.rank), '[]'::jsonb)
    into v_result
  from (
    select row_number() over (order by a.score desc, a.duration_seconds asc, a.submitted_at asc) as rank,
           a.student_id, p.full_name, p.class_name, a.score, a.total,
           a.percentage, a.duration_seconds, a.submitted_at
    from public.final_assessment_attempts a
    join public.profiles p on p.id = a.student_id
    where a.submitted_at is not null
      and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope))
    order by a.score desc, a.duration_seconds asc, a.submitted_at asc
  ) t;

  return v_result;
end;
$$;

revoke all on function public.admin_leaderboard() from public;
grant execute on function public.admin_leaderboard() to authenticated;


-- ============================================================================
-- SPOC Solat Mercu Kejayaan — Kunci modul berurutan
-- Jalankan selepas 004_teachers_and_classes.sql.
--
-- Peraturan:
--   1. Modul 1 sentiasa terbuka.
--   2. Modul seterusnya hanya terbuka selepas SEMUA modul sebelumnya selesai
--      (semua nota/slaid dilihat DAN kuiz modul lulus).
--   3. Kuiz modul hanya boleh dihantar selepas semua nota modul itu selesai.
--   4. Jika kuiz gagal, modul seterusnya kekal terkunci sehingga kuiz lulus.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- Helper: adakah modul ini terbuka untuk pelajar?
-- ---------------------------------------------------------------------------
create or replace function public.is_lesson_unlocked(p_student_id uuid, p_lesson_id text)
returns boolean
language sql
stable
security definer
set search_path = public
as $$
  with target as (
    select "order" from public.course_lessons where id = p_lesson_id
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
        where prev."order" < t."order"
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
  ), false);
$$;

revoke all on function public.is_lesson_unlocked(uuid, text) from public;

-- ---------------------------------------------------------------------------
-- Tanda slaid dilihat — tolak jika modul masih terkunci
-- ---------------------------------------------------------------------------
create or replace function public.mark_slide_viewed(p_lesson_id text, p_slide_id text)
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_lesson public.course_lessons;
  v_result jsonb;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_lesson from public.course_lessons where id = p_lesson_id;
  if not found then
    raise exception 'Modul tidak dijumpai.';
  end if;
  if not (p_slide_id = any(v_lesson.slide_ids)) then
    raise exception 'Slaid tidak sah.';
  end if;
  if not public.is_lesson_unlocked(auth.uid(), p_lesson_id) then
    raise exception 'Modul ini masih dikunci. Selesaikan modul sebelumnya dahulu.';
  end if;

  insert into public.slide_progress (student_id, lesson_id, slide_id, viewed_at)
  values (auth.uid(), p_lesson_id, p_slide_id, now())
  on conflict (student_id, slide_id) do nothing;

  v_result := public.recalc_lesson_progress(auth.uid(), p_lesson_id);
  return v_result;
end;
$$;

revoke all on function public.mark_slide_viewed(text, text) from public;
grant execute on function public.mark_slide_viewed(text, text) to authenticated;

-- ---------------------------------------------------------------------------
-- Dashboard pelajar — tambah status unlocked / slides_completed
-- ---------------------------------------------------------------------------
create or replace function public.get_dashboard()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_profile public.profiles;
  v_lessons jsonb;
  v_total_lessons int;
  v_completed_lessons int;
  v_course_pct int;
  v_attempt public.final_assessment_attempts;
  v_final jsonb;
  v_cert jsonb;
  v_all_complete boolean;
  v_rank int;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then
    raise exception 'Profil tidak dijumpai.';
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
             where qa.student_id = auth.uid() and qa.quiz_id = cl.quiz_id and qa.passed = true
           ) as quiz_passed,
           coalesce(lp.completed, false) as completed,
           (coalesce(lp.slides_viewed, 0) >= cl.total_slides) as slides_completed,
           case
             when cl."order" = 1 then true
             when coalesce(lp.completed, false) then true
             else not exists (
               select 1
               from public.course_lessons prev
               where prev."order" < cl."order"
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
  ) t;

  select count(*) into v_total_lessons from public.course_lessons;
  select count(*) into v_completed_lessons
  from public.lesson_progress
  where student_id = auth.uid() and completed = true;
  v_course_pct := case when v_total_lessons = 0 then 0
                       else round(v_completed_lessons::numeric / v_total_lessons * 100)::int end;

  v_all_complete := public.has_completed_all_modules(auth.uid());

  select * into v_attempt
  from public.final_assessment_attempts
  where student_id = auth.uid();

  if v_attempt.id is null then
    if v_all_complete then
      v_final := jsonb_build_object('status', 'READY');
    else
      v_final := jsonb_build_object('status', 'LOCKED', 'locked_reason', 'Selesaikan semua modul dahulu.');
    end if;
  elsif v_attempt.submitted_at is not null then
    v_rank := public.rank_for(v_attempt.score, v_attempt.duration_seconds, v_attempt.submitted_at);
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
  where c.student_id = auth.uid();

  return jsonb_build_object(
    'profile', jsonb_build_object(
      'id', v_profile.id,
      'email', v_profile.email,
      'full_name', v_profile.full_name,
      'class_name', v_profile.class_name,
      'role', v_profile.role,
      'profile_completed', v_profile.profile_completed,
      'created_at', v_profile.created_at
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
-- Hantar kuiz modul — wajib nota selesai + modul terbuka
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
  v_score int;
  v_total int;
  v_pct int;
  v_passed boolean;
  v_attempt_id uuid;
  v_review jsonb;
  v_progress jsonb;
  v_total_slides int;
  v_slides_viewed int;
begin
  if auth.uid() is null then
    raise exception 'Sesi tamat.';
  end if;
  if jsonb_typeof(p_answers) <> 'object' then
    raise exception 'Jawapan tidak sah.';
  end if;

  select * into v_profile from public.profiles where id = auth.uid();
  if not found then raise exception 'Profil tidak dijumpai.'; end if;
  if not v_profile.profile_completed then raise exception 'Lengkapkan profil terlebih dahulu.'; end if;

  select * into v_quiz from public.course_quizzes where id = p_quiz_id;
  if not found or v_quiz.kind <> 'MODULE' then
    raise exception 'Kuiz tidak dijumpai.';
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

  if (select count(*) from jsonb_object_keys(p_answers)) <> v_quiz.question_count then
    raise exception 'Jawab semua % soalan.', v_quiz.question_count;
  end if;
  if exists (
    select 1 from public.question_keys qk
    where qk.quiz_id = p_quiz_id and not (p_answers ? qk.question_id)
  ) then
    raise exception 'Jawapan tidak lengkap.';
  end if;

  select coalesce(sum(qk.points) filter (where p_answers->>qk.question_id = qk.correct_answer), 0),
         coalesce(sum(qk.points), 0)
    into v_score, v_total
  from public.question_keys qk
  where qk.quiz_id = p_quiz_id;

  if v_total <= 0 then raise exception 'Kuiz belum mempunyai soalan.'; end if;
  v_pct := round(v_score::numeric / v_total * 100)::int;
  v_passed := v_pct >= v_quiz.passing_score;

  insert into public.quiz_attempts
    (student_id, quiz_id, score, total, percentage, passed, answers, completed_at)
  values
    (auth.uid(), p_quiz_id, v_score, v_total, v_pct, v_passed, p_answers, now())
  returning id into v_attempt_id;

  v_progress := public.recalc_lesson_progress(auth.uid(), v_quiz.lesson_id);

  select jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'correct_answer', qk.correct_answer,
           'explanation', qk.explanation,
           'given', coalesce(p_answers->>qk.question_id, ''),
           'is_correct', (p_answers->>qk.question_id = qk.correct_answer)
         ) order by qk.question_id)
    into v_review
  from public.question_keys qk
  where qk.quiz_id = p_quiz_id;

  perform public.enqueue_sheet_sync('QUIZ_ATTEMPT', jsonb_build_object(
    'attempt_id', v_attempt_id,
    'student_id', auth.uid(),
    'student_name', v_profile.full_name,
    'class_name', v_profile.class_name,
    'email', v_profile.email,
    'quiz_id', p_quiz_id,
    'quiz_title', v_quiz.title,
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'passed', v_passed,
    'completed_at', now()
  ));

  return jsonb_build_object(
    'score', v_score,
    'total', v_total,
    'percentage', v_pct,
    'passed', v_passed,
    'passing_score', v_quiz.passing_score,
    'review', coalesce(v_review, '[]'::jsonb),
    'lesson_completed', coalesce((v_progress->>'completed')::boolean, false)
  );
end;
$$;

revoke all on function public.submit_quiz(text, jsonb) from public;
grant execute on function public.submit_quiz(text, jsonb) to authenticated;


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



-- ============================================================================
-- AUTO-GENERATED oleh scripts/generate-answer-keys.mjs
-- Kursus: Solat Mercu Kejayaan (solat-mercu-kejayaan)
-- Jalankan selepas 001, 002, 004, 005 dan 006.
-- ============================================================================

-- Bersihkan metadata kursus ini sahaja (kemajuan pelajar tidak dipadam).
delete from public.question_keys where quiz_id in (select id from public.course_quizzes where course_id = 'solat-mercu-kejayaan');
delete from public.course_quizzes where course_id = 'solat-mercu-kejayaan';
delete from public.course_lessons where course_id = 'solat-mercu-kejayaan';

-- Metadata modul
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-1-pengenalan-dalil', 'solat-mercu-kejayaan', 'Modul 1: Pengenalan, Maksud dan Dalil Kewajipan Solat', 1, 6, 'quiz-m1', array['m1-s1', 'm1-s2', 'm1-s3', 'm1-s4', 'm1-s5', 'm1-s6']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-2-syarat-pembatal', 'solat-mercu-kejayaan', 'Modul 2: Syarat Wajib, Syarat Sah dan Perkara yang Membatalkan Solat', 2, 5, 'quiz-m2', array['m2-s1', 'm2-s2', 'm2-s3', 'm2-s4', 'm2-s5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-3-rukun', 'solat-mercu-kejayaan', 'Modul 3: Rukun-Rukun Solat', 3, 6, 'quiz-m3', array['m3-s1', 'm3-s2', 'm3-s3', 'm3-s4', 'm3-s5', 'm3-s6']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-4-sunat-ab-ad-hai-at', 'solat-mercu-kejayaan', 'Modul 4: Sunat Ab''ad dan Sunat Hai''at', 4, 5, 'quiz-m4', array['m4-s1', 'm4-s2', 'm4-s3', 'm4-s4', 'm4-s5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-5-akibat-hikmah', 'solat-mercu-kejayaan', 'Modul 5: Akibat Meninggalkan Solat dan Hikmah Solat', 5, 5, 'quiz-m5', array['m5-s1', 'm5-s2', 'm5-s3', 'm5-s4', 'm5-s5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-6-sains', 'solat-mercu-kejayaan', 'Modul 6: Kelebihan Solat dari Sudut Sains', 6, 5, 'quiz-m6', array['m6-s1', 'm6-s2', 'm6-s3', 'm6-s4', 'm6-s5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('modul-7-khusyuk', 'solat-mercu-kejayaan', 'Modul 7: Khusyuk dalam Solat', 7, 6, 'quiz-m7', array['m7-s1', 'm7-s2', 'm7-s3', 'm7-s4', 'm7-s5', 'm7-s6']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;

-- Metadata kuiz
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m1', 'solat-mercu-kejayaan', 'modul-1-pengenalan-dalil', 'Kuiz Modul 1: Pengenalan dan Dalil Solat', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m2', 'solat-mercu-kejayaan', 'modul-2-syarat-pembatal', 'Kuiz Modul 2: Syarat dan Pembatal Solat', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m3', 'solat-mercu-kejayaan', 'modul-3-rukun', 'Kuiz Modul 3: Rukun Solat', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m4', 'solat-mercu-kejayaan', 'modul-4-sunat-ab-ad-hai-at', 'Kuiz Modul 4: Sunat Ab''ad dan Hai''at', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m5', 'solat-mercu-kejayaan', 'modul-5-akibat-hikmah', 'Kuiz Modul 5: Akibat dan Hikmah Solat', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m6', 'solat-mercu-kejayaan', 'modul-6-sains', 'Kuiz Modul 6: Kelebihan Solat dari Sudut Sains', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-m7', 'solat-mercu-kejayaan', 'modul-7-khusyuk', 'Kuiz Modul 7: Khusyuk dalam Solat', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('quiz-pentaksiran-akhir', 'solat-mercu-kejayaan', null, 'Pentaksiran Akhir — 20 Soalan', 'FINAL', 0, 20) on conflict (id) do update set course_id = excluded.course_id, lesson_id = null, title = excluded.title, kind = 'FINAL', passing_score = excluded.passing_score, question_count = excluded.question_count;

-- Kunci jawapan kuiz modul
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m1-q1', 'quiz-m1', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah maksud solat dari segi bahasa?', 1, 1, 'Dari segi bahasa, solat bermaksud doa.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m1-q2', 'quiz-m1', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Bilakah ibadah solat mula difardukan ke atas umat Islam?', 1, 1, 'Solat difardukan pada malam Israk dan Mikraj, dua tahun sebelum hijrah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m1-q3', 'quiz-m1', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah hukum menunaikan solat fardu lima waktu bagi setiap Muslim mukallaf?', 1, 1, 'Solat fardu lima waktu ialah tuntutan fardu ain ke atas setiap individu Muslim mukallaf.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m1-q4', 'quiz-m1', 'MODULE', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah BUKAN keistimewaan ibadah solat?', 1, 1, 'Solat tidak boleh ditinggalkan; ia tiang agama dan amalan pertama yang dihitung.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m1-q5', 'quiz-m1', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah terjemahan Surah Al-Baqarah ayat 43 yang menjadi dalil kewajipan solat?', 1, 1, 'Ayat 43 menyuruh mendirikan solat, menunaikan zakat dan rukuk bersama orang yang rukuk.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m2-q1', 'quiz-m2', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah syarat wajib solat?', 1, 1, 'Syarat wajib solat: Islam, baligh, berakal, dan suci daripada haid serta nifas.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m2-q2', 'quiz-m2', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Berapakah bilangan syarat sah solat?', 1, 1, 'Terdapat 5 syarat sah solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m2-q3', 'quiz-m2', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah membatalkan solat?', 1, 1, 'Bercakap dengan sengaja walaupun sedikit membatalkan solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m2-q4', 'quiz-m2', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Ahmad berhadas selepas salam pertama tetapi sebelum salam kedua. Apakah hukum solatnya?', 1, 1, 'Perkara yang membatalkan solat ialah berhadas sebelum salam yang pertama. Selepas salam pertama, solat sudah sempurna.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m2-q5', 'quiz-m2', 'MODULE', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah BUKAN perkara yang membatalkan solat?', 1, 1, 'Membaca Al-Fatihah ialah rukun solat, bukan pembatal.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m3-q1', 'quiz-m3', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Berapakah jumlah keseluruhan rukun solat?', 1, 1, 'Terdapat 13 rukun solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m3-q2', 'quiz-m3', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah rukun qalbi dalam solat?', 1, 1, 'Rukun qalbi ialah niat yang wajib diniatkan di dalam hati.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m3-q3', 'quiz-m3', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah rukun qauli?', 1, 1, 'Membaca Al-Fatihah ialah rukun qauli yang wajib dilafazkan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m3-q4', 'quiz-m3', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah tiga elemen utama yang perlu ada dalam niat solat?', 1, 1, 'Niat perlu merangkumi qasad (tujuan), ta''arrud (menyatakan fardu) dan ta''yin (menentukan jenis solat).', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m3-q5', 'quiz-m3', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah rukun fi''li yang wajib disertakan tamakninah?', 1, 1, 'Rukuk, iktidal, sujud dan duduk antara dua sujud wajib disertakan tamakninah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m4-q1', 'quiz-m4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah perbezaan utama antara sunat ab''ad dengan sunat hai''at dari segi hukum meninggalkannya?', 1, 1, 'Meninggalkan sunat ab''ad disunatkan digantikan dengan sujud sahwi; sunat hai''at tidak.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m4-q2', 'quiz-m4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Bilakah sujud sahwi dilakukan?', 1, 1, 'Sujud sahwi dilakukan sebelum memberi salam.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m4-q3', 'quiz-m4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah bacaan ketika sujud sahwi?', 1, 1, 'Bacaan sujud sahwi ialah Subhana man la yanamu wa la yashu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m4-q4', 'quiz-m4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah termasuk dalam sunat ab''ad?', 1, 1, 'Duduk tahiyat awal ialah salah satu daripada tujuh sunat ab''ad.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m4-q5', 'quiz-m4', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Duduk tawarruk dilakukan ketika…', 1, 1, 'Duduk tawarruk dilakukan ketika tahiyat akhir; duduk iftirasy pada tempat selainnya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m5-q1', 'quiz-m5', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah hukum bagi orang Islam yang meninggalkan solat fardu secara sengaja?', 1, 1, 'Meninggalkan solat fardu dengan sengaja menanggung dosa besar.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m5-q2', 'quiz-m5', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah nama neraka yang disebut dalam Surah Al-Muddathir ayat 42–43 bagi golongan yang meninggalkan solat?', 1, 1, 'Surah Al-Muddathir menyebut neraka Saqar.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m5-q3', 'quiz-m5', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Dalam keadaan bagaimanakah perbuatan meninggalkan solat boleh menyebabkan seseorang menjadi kafir?', 1, 1, 'Menolak atau mengingkari kefarduan solat boleh menyebabkan seseorang menjadi kafir.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m5-q4', 'quiz-m5', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah hikmah solat terhadap kesihatan mental dan emosi?', 1, 1, 'Solat menjadi penawar stres dan memberikan kebahagiaan serta ketenangan jiwa.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m5-q5', 'quiz-m5', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Bagaimanakah ibadah solat dapat memberi kesan positif kepada pembentukan masyarakat?', 1, 1, 'Solat mencegah keji dan mungkar serta melahirkan masyarakat yang harmoni.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m6-q1', 'quiz-m6', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah manfaat pergerakan berdiri, takbiratul ihram dan qiam?', 1, 1, 'Berdiri dan qiam meluruskan tulang belakang serta membesarkan rongga dada.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m6-q2', 'quiz-m6', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Bagaimanakah pergerakan rukuk dan iktidal membantu masalah fizikal?', 1, 1, 'Rukuk dan iktidal mengelakkan sakit tulang belakang serta menjadi terapi sakit pinggang.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m6-q3', 'quiz-m6', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah manfaat posisi sujud dari sudut sains?', 1, 1, 'Sujud meningkatkan pengaliran darah dan oksigen ke otak serta daya ingatan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m6-q4', 'quiz-m6', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah kebaikan membengkokkan jari kaki ketika sujud, iftirasy dan tawarruk?', 1, 1, 'Pergerakan ini melancarkan darah ke jantung dan merendahkan risiko penyakit jantung.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m6-q5', 'quiz-m6', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah tujuh anggota sujud?', 1, 1, 'Tujuh anggota sujud: dahi, dua tapak tangan, dua lutut dan dua hujung jari kaki.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m7-q1', 'quiz-m7', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah maksud khusyuk dari segi bahasa?', 1, 1, 'Khusyuk dari segi bahasa bermaksud senyap, tunduk dan merendah diri.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m7-q2', 'quiz-m7', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah kepentingan khusyuk dalam solat?', 1, 1, 'Khusyuk membolehkan seseorang merasai kemanisan iman.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m7-q3', 'quiz-m7', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah penghalang khusyuk dalam solat?', 1, 1, 'Sumber haram menghalang kekhusyukan hati di hadapan Allah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m7-q4', 'quiz-m7', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Apakah persediaan yang perlu dilakukan sebelum menunaikan solat untuk mencapai khusyuk?', 1, 1, 'Persediaan termasuk awal waktu, wuduk sempurna, rawatib dan menjauhkan gangguan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('m7-q5', 'quiz-m7', 'MODULE', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Bagaimanakah peranan hati dapat membantu seseorang khusyuk semasa solat?', 1, 1, 'Hati hendaklah yakin Allah melihat dan menganggap solat itu sebagai solat terakhir.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Kunci jawapan pentaksiran akhir
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q01', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Apakah maksud solat dari segi bahasa?', 1, 1, 'Solat dari segi bahasa bermaksud doa.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q02', 'quiz-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Antara berikut, yang manakah merupakan syarat wajib solat?', 1, 1, 'Syarat wajib solat: Islam, baligh, berakal, dan suci daripada haid serta nifas.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q03', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Pilih pernyataan yang tepat mengenai konsep Rukun Qauli dalam solat.', 1, 1, 'Rukun qauli wajib dilafazkan dengan suara sekadar didengari telinga sendiri.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q04', 'quiz-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Berdasarkan kajian sains, bagaimanakah pergerakan sujud dapat membantu meningkatkan daya ingatan dan kecerdasan otak?', 1, 1, 'Sujud meningkatkan pengaliran darah dan oksigen ke otak sehingga daya ingatan meningkat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q05', 'quiz-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Ahmad sedang menunaikan solat Asar. Tiba-tiba beliau ketawa sehingga mengeluarkan bunyi dua huruf yang jelas. Apakah hukum solat Ahmad?', 1, 1, 'Ketawa sehingga zahir dua huruf yang difahami membatalkan solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q06', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Siti terlupa membaca doa qunut ketika menunaikan solat Subuh dan terus turun untuk sujud. Apakah tindakan yang disunatkan ke atas Siti sebelum memberi salam?', 1, 1, 'Doa qunut ialah sunat ab''ad; jika tertinggal, disunatkan sujud sahwi.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q07', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Analisiskan perbezaan antara dua situasi berikut. Situasi X: Karim membaca Surah Al-Fatihah di dalam hati tanpa menggerakkan bibir. Situasi Y: Zainal membaca doa iftitah di dalam hati tanpa suara. Apakah status sah solat bagi kedua-dua individu tersebut?', 1, 1, 'Al-Fatihah ialah rukun qauli yang wajib dilafazkan; doa iftitah ialah sunat hai''at yang boleh dibaca dalam hati.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q08', 'quiz-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Apakah perbezaan utama dari segi hukum antara orang yang meninggalkan solat kerana malas dengan orang yang meninggalkan solat kerana mengingkari kefarduannya?', 1, 1, 'Meninggalkan solat kerana malas berdosa besar; mengingkari kefarduan solat boleh menyebabkan kufur.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q09', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Faris menunaikan solat Zohor dengan menyempurnakan kesemua 13 rukun solat, namun beliau memakai pakaian yang dibeli daripada hasil wang curi. Nilaikan kesan perbuatan tersebut terhadap solat Faris berdasarkan tajuk khusyuk dalam solat.', 1, 1, 'Sumber haram menghalang kekhusyukan, tetapi tidak membatalkan solat secara automatik.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q10', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Anda diminta menyusun satu urutan pelan persediaan diri sebelum solat yang paling tepat bagi memastikan ibadah solat yang ditunaikan sah dan mencapai tahap khusyuk yang optimum. Pilih susunan terbaik:', 1, 1, 'Susunan logik: wuduk, menutup aurat dan kiblat, jauhkan gangguan, kemudian rawatib.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q11', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Ibadah solat mula difardukan ke atas umat Islam pada malam peristiwa Israk dan Mikraj, iaitu dua tahun sebelum hijrah.', 1, 1, 'Solat difardukan pada malam Israk dan Mikraj, dua tahun sebelum hijrah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q12', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Meninggalkan perkara sunat hai''at seperti membaca tasbih ketika rukuk tidak membatalkan solat dan tidak perlu digantikan dengan sujud sahwi.', 1, 1, 'Sunat hai''at yang ditinggalkan tidak membatalkan solat dan tidak perlu sujud sahwi.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q13', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Aiman menggaru pipinya menggunakan tangan sebanyak tiga kali berturut-turut semasa sedang membaca Surah Al-Fatihah. Tindakan Aiman tidak membatalkan solatnya kerana beliau tidak bercakap.', 1, 1, 'Pergerakan anggota besar seperti tangan sebanyak tiga kali berturut-turut membatalkan solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q14', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Membengkokkan jari kaki ketika sujud, duduk iftirasy dan duduk tawarruk berfungsi melancarkan pengaliran darah ke jantung serta merendahkan risiko penyakit jantung.', 1, 1, 'Pergerakan tersebut melancarkan darah ke jantung dan merendahkan risiko penyakit jantung.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q15', 'quiz-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Menunaikan solat dalam keadaan makanan kegemaran sudah terhidang dan perut sedang lapar adalah tindakan yang wajar untuk menguji tahap kesabaran dan khusyuk seseorang.', 1, 1, 'Solat ketika makanan terhidang atau ketika lapar ialah penghalang khusyuk, bukan tindakan yang wajar.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q16', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Padankan pernyataan berikut: Elemen niat yang menentukan jenis solat yang hendak ditunaikan seperti solat Zohor atau Asar.', 1, 1, 'Ta''yin ialah elemen niat yang menentukan jenis solat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q17', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Padankan pernyataan berikut: Nama neraka yang dihuni oleh golongan yang meninggalkan solat berdasarkan Surah Al-Muddathir ayat 42–43.', 1, 1, 'Surah Al-Muddathir menyebut neraka Saqar.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q18', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Padankan pernyataan berikut: Cara duduk yang disunatkan ketika membaca tahiyat akhir dalam solat.', 1, 1, 'Duduk tawarruk disunatkan ketika tahiyat akhir.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q19', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Padankan pernyataan berikut: Pergerakan solat yang menjadi terapi untuk merawat dan mengurangkan sakit pinggang dari sudut sains.', 1, 1, 'Rukuk dan iktidal menjadi terapi sakit pinggang.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('final-q20', 'quiz-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Padankan pernyataan berikut: Tindakan dalaman yang dirangka semasa solat dengan meyakini Allah SWT melihat kita serta menganggapnya sebagai solat terakhir.', 1, 1, 'Peranan hati termasuk yakin Allah melihat dan menganggap solat sebagai solat terakhir.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Pastikan tetapan lalai wujud.
insert into public.app_settings (key, value) values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '') on conflict (key) do nothing;


-- ============================================================================
-- AUTO-GENERATED oleh scripts/generate-answer-keys.mjs
-- Kursus: Ketaatan Malaikat (ketaatan-malaikat)
-- Jalankan selepas 001, 002, 004, 005 dan 006.
-- ============================================================================

-- Bersihkan metadata kursus ini sahaja (kemajuan pelajar tidak dipadam).
delete from public.question_keys where quiz_id in (select id from public.course_quizzes where course_id = 'ketaatan-malaikat');
delete from public.course_quizzes where course_id = 'ketaatan-malaikat';
delete from public.course_lessons where course_id = 'ketaatan-malaikat';

-- Metadata modul
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('t2-modul-1', 'ketaatan-malaikat', 'Modul 1: Pengertian & Dalil Kewajipan Beriman kepada Malaikat', 1, 5, 't2-kuiz-modul-1', array['m1-k1', 'm1-k2', 'm1-k3', 'm1-k4', 'm1-k5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('t2-modul-2', 'ketaatan-malaikat', 'Modul 2: Nama & Tugas Malaikat', 2, 5, 't2-kuiz-modul-2', array['m2-k1', 'm2-k2', 'm2-k3', 'm2-k4', 'm2-k5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('t2-modul-3', 'ketaatan-malaikat', 'Modul 3: Perbezaan antara Malaikat dengan Manusia', 3, 5, 't2-kuiz-modul-3', array['m3-k1', 'm3-k2', 'm3-k3', 'm3-k4', 'm3-k5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;
insert into public.course_lessons (id, course_id, title, "order", total_slides, quiz_id, slide_ids) values ('t2-modul-4', 'ketaatan-malaikat', 'Modul 4: Hikmah Beriman kepada Malaikat', 4, 5, 't2-kuiz-modul-4', array['m4-k1', 'm4-k2', 'm4-k3', 'm4-k4', 'm4-k5']::text[]) on conflict (id) do update set course_id = excluded.course_id, title = excluded.title, "order" = excluded."order", total_slides = excluded.total_slides, quiz_id = excluded.quiz_id, slide_ids = excluded.slide_ids;

-- Metadata kuiz
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('t2-kuiz-modul-1', 'ketaatan-malaikat', 't2-modul-1', 'Pengukuhan Modul 1 — Isi Tempat Kosong', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('t2-kuiz-modul-2', 'ketaatan-malaikat', 't2-modul-2', 'Pengukuhan Modul 2 — Padanan', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('t2-kuiz-modul-3', 'ketaatan-malaikat', 't2-modul-3', 'Pengukuhan Modul 3 — Betul atau Salah', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('t2-kuiz-modul-4', 'ketaatan-malaikat', 't2-modul-4', 'Pengukuhan Modul 4 — Soalan Objektif', 'MODULE', 80, 5) on conflict (id) do update set course_id = excluded.course_id, lesson_id = excluded.lesson_id, title = excluded.title, kind = excluded.kind, passing_score = excluded.passing_score, question_count = excluded.question_count;
insert into public.course_quizzes (id, course_id, lesson_id, title, kind, passing_score, question_count) values ('t2-pentaksiran-akhir', 'ketaatan-malaikat', null, 'Pentaksiran Akhir — Ketaatan Malaikat', 'FINAL', 0, 20) on conflict (id) do update set course_id = excluded.course_id, lesson_id = null, title = excluded.title, kind = 'FINAL', passing_score = excluded.passing_score, question_count = excluded.question_count;

-- Kunci jawapan kuiz modul
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m1-q1', 't2-kuiz-modul-1', 'MODULE', 'cahaya', '{"correct":"cahaya","accepted":["cahaya"]}'::jsonb, 'FILL_BLANK', 'Beriman kepada malaikat bermaksud yakin bahawa malaikat merupakan makhluk Allah SWT yang dijadikan daripada {{blank}}.', 1, 1, 'Malaikat diciptakan daripada cahaya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m1-q2', 't2-kuiz-modul-1', 'MODULE', 'perintah', '{"correct":"perintah","accepted":["perintah"]}'::jsonb, 'FILL_BLANK', 'Para malaikat sentiasa mentaati segala {{blank}} Allah SWT dan tidak pernah melanggar larangan-Nya.', 1, 1, 'Para malaikat sentiasa mentaati perintah Allah SWT.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m1-q3', 't2-kuiz-modul-1', 'MODULE', 'malaikat', '{"correct":"malaikat","accepted":["malaikat"]}'::jsonb, 'FILL_BLANK', 'Dalam Surah Al-Baqarah ayat 177, Allah SWT menegaskan bahawa kebajikan yang sebenar ialah beriman kepada Allah, hari akhirat, {{blank}}, dan kitab.', 1, 1, 'Surah Al-Baqarah 2:177 menyebut iman kepada Allah, hari akhirat, malaikat dan kitab.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m1-q4', 't2-kuiz-modul-1', 'MODULE', 'Umar bin Al-Khattab RA', '{"correct":"Umar bin Al-Khattab RA","accepted":["Umar bin Al-Khattab RA"]}'::jsonb, 'FILL_BLANK', 'Hadis mengenai rukun iman yang ditanya oleh Malaikat Jibril AS kepada Rasulullah SAW diriwayatkan oleh sahabat baginda iaitu {{blank}}.', 1, 1, 'Hadis Jibril diriwayatkan daripada Umar bin Al-Khattab RA.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m1-q5', 't2-kuiz-modul-1', 'MODULE', '600', '{"correct":"600","accepted":["600"]}'::jsonb, 'FILL_BLANK', 'Menurut riwayat Ibnu Mas''ud RA, Rasulullah SAW pernah melihat Malaikat Jibril AS memiliki sebanyak {{blank}} sayap.', 1, 1, 'Nabi SAW melihat Jibril AS dengan 600 sayap.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m2-q1', 't2-kuiz-modul-2', 'MODULE', null, '{"pairs":{"1":"C","2":"E","3":"A","4":"D","5":"B"}}'::jsonb, 'MATCHING', 'Padankan nama malaikat di Ruang A dengan tugasnya yang tepat di Ruang B.', 5, 5, 'Mikail mengurus rezeki; Atid mencatat amalan jahat; Israfil meniup sangkakala; Munkar dan Nakir menyoal di alam barzakh; Malik menjaga neraka.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m3-q1', 't2-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Malaikat dicipta daripada cahaya manakala manusia dicipta daripada tanah dan air mani.', 1, 1, 'Malaikat dicipta daripada cahaya; manusia daripada tanah dan air mani.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m3-q2', 't2-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Para malaikat mempunyai jantina tertentu dan saling berkahwin seperti manusia.', 1, 1, 'Malaikat tidak berjantina dan tidak bernafsu untuk berkahwin.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m3-q3', 't2-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Malaikat tidak makan, tidak minum dan tidak akan mati sehinggalah tiba hari kiamat.', 1, 1, 'Malaikat tidak makan, tidak minum dan tidak mati sehingga hari kiamat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m3-q4', 't2-kuiz-modul-3', 'MODULE', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Setiap kali malaikat melaksanakan tugas yang diperintahkan oleh Allah SWT, mereka akan dikurniakan ganjaran pahala yang berlipat ganda.', 1, 1, 'Malaikat menjalankan tanggungjawab tanpa mendapat balasan pahala.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m3-q5', 't2-kuiz-modul-3', 'MODULE', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Berdasarkan Surah Al-Tahrim ayat 6, malaikat penjaga neraka bersifat keras kasar layanannya dan tidak pernah menderhaka kepada perintah Allah SWT.', 1, 1, 'Surah Al-Tahrim 66:6 menyatakan malaikat penjaga neraka tidak menderhaka kepada Allah.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m4-q1', 't2-kuiz-modul-4', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Mengapakah beriman kepada malaikat dapat meningkatkan keimanan seseorang kepada Allah SWT?', 1, 1, 'Menyedari kehebatan kekuasaan Allah yang menciptakan makhluk ghaib seperti malaikat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m4-q2', 't2-kuiz-modul-4', 'MODULE', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Bagaimanakah keyakinan terhadap tugas Malaikat Raqib dan Atid dapat membentuk sikap berwaspada dalam diri seorang pelajar?', 1, 1, 'Raqib mencatat kebaikan dan Atid mencatat keburukan; semua akan dihisab.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m4-q3', 't2-kuiz-modul-4', 'MODULE', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Pilih terjemahan Surah Qaf ayat 18 yang menjelaskan tentang pengawasan malaikat.', 1, 1, 'Surah Qaf 50:18 menegaskan setiap perkataan dicatat oleh malaikat pengawas.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m4-q4', 't2-kuiz-modul-4', 'MODULE', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Pilih dua hikmah beriman kepada malaikat yang berkait rapat dengan pembentukan akhlak dan peribadi Muslim.', 1, 1, 'Hikmah beriman kepada malaikat termasuk menggalakkan amal soleh dan menambahkan rasa gerun untuk berbuat jahat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-m4-q5', 't2-kuiz-modul-4', 'MODULE', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Pilih doa yang digalakkan untuk diamalkan oleh umat Islam berkaitan buku catatan amalan pada hari akhirat.', 1, 1, 'Doa memohon kitab amalan di tangan kanan dan dijauhkan daripada tangan kiri.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Kunci jawapan pentaksiran akhir
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q1', 't2-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Apakah bahan kejadian malaikat yang wajib diyakini oleh setiap Muslim?', 1, 1, 'Malaikat diciptakan daripada cahaya.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q2', 't2-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Pilih pernyataan yang tepat mengenai tugas Malaikat Mikail.', 1, 1, 'Mikail bertugas mengurus rezeki, menurunkan hujan dan menumbuhkan tanaman.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q3', 't2-pentaksiran-akhir', 'FINAL', 'A', '{"correct":"A"}'::jsonb, 'MCQ', 'Ahmad sedang tekun mengulang kaji pelajaran di perpustakaan untuk menghadapi peperiksaan. Berdasarkan nota mengenai tugas-tugas lain malaikat, apakah penghormatan yang diberikan oleh para malaikat kepada Ahmad?', 1, 1, 'Para malaikat menghamparkan sayap kepada orang yang menuntut ilmu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q4', 't2-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Perhatikan situasi berikut. Situasi P: Ali menyebarkan berita palsu tentang rakan sekelasnya di kumpulan sembang media sosial. Situasi Q: Aminah membantu gurunya mengangkat buku-buku latihan ke bilik guru dengan ikhlas. Berdasarkan tugas malaikat, analisiskan malaikat manakah yang bertanggungjawab mencatat tindakan bagi kedua-dua situasi tersebut.', 1, 1, 'Atid mencatat amalan jahat (Situasi P) dan Raqib mencatat amalan baik (Situasi Q).', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q5', 't2-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Seseorang yang benar-benar beriman kepada malaikat tidak akan berani melakukan rasuah atau menipu walaupun ketika berada di dalam bilik yang tertutup seorang diri. Nilaikan kebenaran pernyataan di atas berdasarkan hikmah beriman kepada malaikat.', 1, 1, 'Keimanan kepada malaikat menimbulkan kesedaran bahawa setiap perbuatan diawasi dan akan dihisab.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q6', 't2-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', 'Anda diminta menghasilkan satu kempen kesedaran di sekolah bertemakan “Lisan Terpelihara, Catatan Sejahtera” berpandukan Surah Qaf ayat 18. Apakah intipati mesej utama yang paling sesuai dijadikan slogan kempen tersebut?', 1, 1, 'Surah Qaf 50:18 menegaskan setiap perkataan dicatat oleh malaikat pengawas.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q7', 't2-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Berdasarkan hadis riwayat Ibnu Mas''ud RA, Nabi Muhammad SAW pernah melihat Malaikat Jibril AS mempunyai sebanyak 600 sayap.', 1, 1, 'Hadis riwayat Ibnu Mas''ud RA menyebut 600 sayap.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q8', 't2-pentaksiran-akhir', 'FINAL', 'SALAH', '{"correct":"SALAH"}'::jsonb, 'TRUE_FALSE', 'Malaikat Malik bertugas menjaga pintu syurga manakala Malaikat Ridhwan bertugas menjaga pintu neraka.', 1, 1, 'Malaikat Ridhwan menjaga syurga, manakala Malaikat Malik menjaga neraka.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q9', 't2-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Persamaan antara malaikat dan manusia ialah kedua-duanya merupakan makhluk ciptaan Allah SWT, namun perbezaannya ialah malaikat tidak mempunyai nafsu makan dan minum manakala manusia memilikinya.', 1, 1, 'Kedua-duanya makhluk Allah; malaikat tidak bernafsu, manusia bernafsu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q10', 't2-pentaksiran-akhir', 'FINAL', 'BETUL', '{"correct":"BETUL"}'::jsonb, 'TRUE_FALSE', 'Seorang pendakwah atau guru yang mengajarkan ilmu kebaikan kepada masyarakat akan didoakan oleh Allah SWT, para malaikat serta seluruh makhluk di langit dan di bumi.', 1, 1, 'Hadis Al-Tirmizi 2685 menyatakan seluruh makhluk mendoakan pengajar kebaikan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q11-14', 't2-pentaksiran-akhir', 'FINAL', null, '{"pairs":{"11":"X","12":"Z","13":"Y","14":"W"}}'::jsonb, 'MATCHING', 'Padankan pernyataan di Ruang A dengan jawapan yang tepat di Ruang B.', 4, 4, '11-X: Izrail mencabut nyawa; 12-Z: Surah Al-Tahrim 66:6; 13-Y: malaikat membisikkan kebaikan; 14-W: aspek tanggungjawab.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q15', 't2-pentaksiran-akhir', 'FINAL', 'Munkar dan Nakir', '{"correct":"Munkar dan Nakir","accepted":["Munkar dan Nakir"]}'::jsonb, 'FILL_BLANK', 'Malaikat yang bertugas menyoal orang yang telah meninggal dunia di dalam kubur ialah {{blank}}.', 1, 1, 'Munkar dan Nakir menyoal di alam barzakh.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q16', 't2-pentaksiran-akhir', 'FINAL', 'mati', '{"correct":"mati","accepted":["mati"]}'::jsonb, 'FILL_BLANK', 'Dari segi sifat, para malaikat tidak akan {{blank}} sehinggalah berlakunya hari kiamat kelak.', 1, 1, 'Malaikat tidak mati sehingga hari kiamat.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q17', 't2-pentaksiran-akhir', 'FINAL', 'kanan', '{"correct":"kanan","accepted":["kanan"]}'::jsonb, 'FILL_BLANK', 'Apabila kita mengamalkan doa berkaitan catatan amalan, kita memohon agar Allah SWT memberikan kitab amalan kita di tangan {{blank}} dan menjauhkan kita daripada menerimanya dengan tangan kiri.', 1, 1, 'Doa memohon kitab amalan di tangan kanan.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q18', 't2-pentaksiran-akhir', 'FINAL', 'D', '{"correct":"D"}'::jsonb, 'MCQ', 'Pilih pernyataan yang paling tepat tentang perbezaan antara Malaikat dengan Manusia dari aspek Fizikal dan Sifat.', 1, 1, 'Malaikat: cahaya, tidak berjantina, tidak bernafsu. Manusia: tanah/air mani, berjantina, bernafsu.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q19', 't2-pentaksiran-akhir', 'FINAL', 'B', '{"correct":"B"}'::jsonb, 'MCQ', '“Keimanan yang teguh terhadap kewujudan malaikat mampu menjadi benteng utama dalam membendung gejala buli siber dan penyebaran fitnah dalam kalangan remaja hari ini.” Pilih hujah yang paling tepat menyokong pernyataan di atas.', 1, 1, 'Keimanan kepada malaikat menimbulkan rasa gerun dan berwaspada dalam setiap percakapan, termasuk di media sosial.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;
insert into public.question_keys (question_id, quiz_id, quiz_kind, correct_answer, answer_key, question_type, question_text, points, sub_question_count, explanation, model_answer, rubric) values ('t2-final-q20', 't2-pentaksiran-akhir', 'FINAL', 'C', '{"correct":"C"}'::jsonb, 'MCQ', 'Sebagai murid yang menghayati peranan Malaikat Raqib dan Atid, pilih pelan tindakan harian yang paling tepat untuk memastikan catatan amalan dipenuhi kebaikan.', 1, 1, 'Pelan terbaik merangkumi ibadah, akhlak di sekolah dan amalan baik pada waktu malam.', null, 'null'::jsonb) on conflict (question_id) do update set quiz_id = excluded.quiz_id, quiz_kind = excluded.quiz_kind, correct_answer = excluded.correct_answer, answer_key = excluded.answer_key, question_type = excluded.question_type, question_text = excluded.question_text, points = excluded.points, sub_question_count = excluded.sub_question_count, explanation = excluded.explanation, model_answer = excluded.model_answer, rubric = excluded.rubric;

-- Pastikan tetapan lalai wujud.
insert into public.app_settings (key, value) values ('sheet_webhook_url', ''), ('sheet_webhook_secret', '') on conflict (key) do nothing;

-- ============================================================================
-- Analisis pentaksiran akhir untuk admin/guru
-- ============================================================================
create or replace function public.admin_final_analysis()
returns jsonb
language plpgsql
security definer
set search_path = public
as $$
declare
  v_scope text[];
  v_questions jsonb;
  v_attempts jsonb;
begin
  v_scope := public.staff_class_scope();

  select coalesce(jsonb_agg(jsonb_build_object(
           'question_id', qk.question_id,
           'quiz_id', qk.quiz_id,
           'course_id', cq.course_id,
           'course_title', co.title,
           'question_text', qk.question_text,
           'question_type', qk.question_type,
           'points', qk.points,
           'correct_answer', qk.correct_answer,
           'answer_key', qk.answer_key
         ) order by cq.course_id, qk.question_id), '[]'::jsonb)
    into v_questions
  from public.question_keys qk
  join public.course_quizzes cq
    on cq.id = qk.quiz_id
   and cq.kind = 'FINAL'
  join public.courses co on co.id = cq.course_id;

  select coalesce(jsonb_agg(jsonb_build_object(
           'id', fa.id,
           'student_id', fa.student_id,
           'student_name', p.full_name,
           'class_name', p.class_name,
           'course_id', fa.course_id,
           'course_title', co.title,
           'submitted_at', fa.submitted_at,
           'score', fa.score,
           'total', fa.total,
           'percentage', fa.percentage,
           'answers', coalesce(fa.answers, '{}'::jsonb),
           'review', coalesce(fa.review, '[]'::jsonb)
         ) order by fa.submitted_at desc), '[]'::jsonb)
    into v_attempts
  from public.final_assessment_attempts fa
  join public.profiles p on p.id = fa.student_id
  join public.courses co on co.id = fa.course_id
  where fa.submitted_at is not null
    and (v_scope is null or public.normalize_class_name(p.class_name) = any(v_scope));

  return jsonb_build_object('questions', v_questions, 'attempts', v_attempts);
end;
$$;

revoke all on function public.admin_final_analysis() from public;
grant execute on function public.admin_final_analysis() to authenticated;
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
