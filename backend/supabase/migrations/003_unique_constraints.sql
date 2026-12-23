-- Enforce unique student full_name (case-insensitive) alongside unique mobile_number, email, username, and enrollment_number

CREATE UNIQUE INDEX IF NOT EXISTS idx_student_profiles_unique_fullname
  ON public.student_profiles (LOWER(TRIM(full_name)));
