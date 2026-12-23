# Workflow: Registration Verification & Post-Approval Email Automation

## Objective
Verify student email via 6-digit OTP (no SMS OTP required), enforce strict uniqueness on name, enrollment number, mobile number, and email, and automatically email formatted HTML login credentials upon Admin/HOD approval.

## Deterministic Steps
1. **Email OTP Verification** (`POST /api/v1/registration/email-otp/send` & `/verify`):
   - Generates a 6-digit HMAC-hashed OTP valid for 5 minutes.
   - Sends clean multipart HTML + plain-text email via `EmailService.sendEmailOtp` (STARTTLS port 587).
2. **Uniqueness & Profile Submission** (`POST /api/v1/registration/submit`):
   - Validates unique `email`, `mobile_number`, `username`, `enrollment_number`, and `full_name` (case-insensitive).
   - Stores registration in `registration_requests` with status `PENDING` and notifies Admins via FCM.
3. **Admin Approval & Automated Credentials Email** (`POST /api/v1/admin/registrations/:id/review`):
   - Creates `student_profiles` (`DEN<enrollment>`) or `teacher_profiles` (`SIP<employeeId>`).
   - Generates a temporary password, updates Firebase Auth user password, and sends an inbox-friendly HTML credentials email via `EmailService.sendApprovalCredentials`.
