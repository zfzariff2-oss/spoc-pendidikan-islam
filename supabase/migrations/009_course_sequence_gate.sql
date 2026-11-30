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
