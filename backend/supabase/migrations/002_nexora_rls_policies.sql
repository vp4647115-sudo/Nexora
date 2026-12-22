-- NEXORA College ERP — Row Level Security (RLS) Policies

ALTER TABLE public.users ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.teacher_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.admin_profiles ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.registration_requests ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_devices ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.audit_logs ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.student_fee_plans ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.fee_installments ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_orders ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_transactions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_receipts ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.financial_ledger ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notifications ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_recipients ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.notification_reads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.assignment_submissions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.drive_file_registry ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.integration_settings ENABLE ROW LEVEL SECURITY;

-- Service role (NestJS backend) bypasses RLS automatically;
-- these policies protect against direct anon/authenticated client queries.

CREATE POLICY "users_self_read" ON public.users
  FOR SELECT USING (firebase_uid = auth.uid()::text);

CREATE POLICY "student_profiles_self_read" ON public.student_profiles
  FOR SELECT USING (
    user_id IN (SELECT id FROM public.users WHERE firebase_uid = auth.uid()::text)
  );

CREATE POLICY "teacher_profiles_self_read" ON public.teacher_profiles
  FOR SELECT USING (
    user_id IN (SELECT id FROM public.users WHERE firebase_uid = auth.uid()::text)
  );

CREATE POLICY "user_devices_self_manage" ON public.user_devices
  FOR ALL USING (
    user_id IN (SELECT id FROM public.users WHERE firebase_uid = auth.uid()::text)
  );

CREATE POLICY "student_fee_plans_self_read" ON public.student_fee_plans
  FOR SELECT USING (
    student_id IN (
      SELECT sp.id FROM public.student_profiles sp
      JOIN public.users u ON u.id = sp.user_id
      WHERE u.firebase_uid = auth.uid()::text
    )
  );

CREATE POLICY "payment_orders_self_read" ON public.payment_orders
  FOR SELECT USING (
    student_id IN (
      SELECT sp.id FROM public.student_profiles sp
      JOIN public.users u ON u.id = sp.user_id
      WHERE u.firebase_uid = auth.uid()::text
    )
  );

CREATE POLICY "notifications_recipient_read" ON public.notification_recipients
  FOR SELECT USING (
    user_id IN (SELECT id FROM public.users WHERE firebase_uid = auth.uid()::text)
  );

CREATE POLICY "assignment_submissions_self_read" ON public.assignment_submissions
  FOR SELECT USING (
    student_id IN (
      SELECT sp.id FROM public.student_profiles sp
      JOIN public.users u ON u.id = sp.user_id
      WHERE u.firebase_uid = auth.uid()::text
    )
  );
