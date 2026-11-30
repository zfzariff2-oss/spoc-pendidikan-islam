-- ============================================================================
-- Analisis pentaksiran akhir untuk admin/guru
--
-- Mengembalikan:
--   questions : semua soalan pentaksiran akhir (T1 + T2) berserta kunci jawapan
--   attempts  : semua percubaan akhir yang telah dihantar dalam skop kelas staf
--
-- Digunakan oleh halaman Keputusan untuk mengira taburan jawapan,
-- Indeks Kesukaran dan Indeks Diskriminasi di frontend.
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
