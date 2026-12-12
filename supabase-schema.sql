-- ═══════════════════════════════════════════════════════════════
-- Lingo Lane — Supabase Schema
-- المتوسطة الأربعون بالطائف · Super Goal 1 · First Intermediate
-- ═══════════════════════════════════════════════════════════════
-- التنفيذ: افتحي Supabase → SQL Editor → الصقي هذا الملف → Run
-- ═══════════════════════════════════════════════════════════════

-- ── 1. جدول الطالبات ──
CREATE TABLE IF NOT EXISTS public.ll_students (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  classroom text NOT NULL,
  xp integer DEFAULT 0 NOT NULL,
  streak_days integer DEFAULT 0,
  last_active date DEFAULT CURRENT_DATE,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(name, classroom)
);
CREATE INDEX IF NOT EXISTS idx_students_classroom ON public.ll_students(classroom);
CREATE INDEX IF NOT EXISTS idx_students_xp ON public.ll_students(xp DESC);

-- ── 2. نتائج الاختبار القبلي والبعدي ──
CREATE TABLE IF NOT EXISTS public.ll_assessments (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES public.ll_students(id) ON DELETE CASCADE,
  kind text NOT NULL CHECK (kind IN ('pre', 'post')),
  score integer NOT NULL,
  total integer NOT NULL,
  correct integer NOT NULL,
  taken_at timestamptz DEFAULT now(),
  UNIQUE(student_id, kind)
);

-- ── 3. تقدم الطالبة في الوحدات ──
CREATE TABLE IF NOT EXISTS public.ll_progress (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES public.ll_students(id) ON DELETE CASCADE,
  unit_num integer NOT NULL CHECK (unit_num BETWEEN 1 AND 8),
  correct integer DEFAULT 0,
  total integer NOT NULL,
  completed boolean DEFAULT false,
  updated_at timestamptz DEFAULT now(),
  UNIQUE(student_id, unit_num)
);

-- ── 4. حسابات المعلمات ──
CREATE TABLE IF NOT EXISTS public.ll_teachers (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email text UNIQUE NOT NULL,
  password_hash text NOT NULL,
  full_name text,
  created_at timestamptz DEFAULT now(),
  last_login timestamptz
);

-- ── 5. سجل النشاط (XP log) ──
CREATE TABLE IF NOT EXISTS public.ll_activity (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  student_id uuid NOT NULL REFERENCES public.ll_students(id) ON DELETE CASCADE,
  action text NOT NULL,
  xp_delta integer DEFAULT 0,
  meta jsonb,
  created_at timestamptz DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_activity_student ON public.ll_activity(student_id, created_at DESC);

-- ── 6. تفعيل Row Level Security ──
ALTER TABLE public.ll_students ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ll_assessments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ll_progress ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ll_teachers ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.ll_activity ENABLE ROW LEVEL SECURITY;

-- ── 7. السياسات (سياسة بسيطة: السماح للمستخدم المجهول — يمكن تشديدها لاحقاً) ──
DROP POLICY IF EXISTS "anon_rw_students" ON public.ll_students;
CREATE POLICY "anon_rw_students" ON public.ll_students FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_rw_assessments" ON public.ll_assessments;
CREATE POLICY "anon_rw_assessments" ON public.ll_assessments FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_rw_progress" ON public.ll_progress;
CREATE POLICY "anon_rw_progress" ON public.ll_progress FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_rw_teachers" ON public.ll_teachers;
CREATE POLICY "anon_rw_teachers" ON public.ll_teachers FOR ALL TO anon USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS "anon_rw_activity" ON public.ll_activity;
CREATE POLICY "anon_rw_activity" ON public.ll_activity FOR ALL TO anon USING (true) WITH CHECK (true);

-- ── 8. عرض لوحة الصدارة ──
CREATE OR REPLACE VIEW public.ll_leaderboard AS
SELECT
  s.id,
  s.name,
  s.classroom,
  s.xp,
  s.streak_days,
  (SELECT COUNT(*) FROM public.ll_progress p WHERE p.student_id = s.id AND p.completed) AS units_done,
  s.updated_at
FROM public.ll_students s
WHERE s.xp > 0
ORDER BY s.xp DESC;

GRANT SELECT ON public.ll_leaderboard TO anon;

-- ── 9. عرض تقرير قياس الأثر ──
CREATE OR REPLACE VIEW public.ll_impact_report AS
SELECT
  s.id,
  s.name,
  s.classroom,
  s.xp,
  pre.score AS pre_score,
  pre.total AS pre_total,
  post.score AS post_score,
  post.total AS post_total,
  (post.score - pre.score) AS growth,
  ROUND(((post.score::numeric - pre.score::numeric) / NULLIF(pre.total, 0) * 100), 1) AS growth_pct,
  pre.taken_at AS pre_date,
  post.taken_at AS post_date
FROM public.ll_students s
LEFT JOIN public.ll_assessments pre ON pre.student_id = s.id AND pre.kind = 'pre'
LEFT JOIN public.ll_assessments post ON post.student_id = s.id AND post.kind = 'post'
ORDER BY s.classroom, s.name;

GRANT SELECT ON public.ll_impact_report TO anon;

-- ═══════════════════════════════════════════════════════════════
-- تم ✓ الجداول جاهزة
-- ═══════════════════════════════════════════════════════════════
