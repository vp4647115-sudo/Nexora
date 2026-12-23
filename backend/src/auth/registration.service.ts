import {
  BadRequestException,
  ConflictException,
  Injectable,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { EmailService } from '../integrations/email/email.service';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { AuditService } from '../security/audit.service';

interface EmailOtpState {
  email: string;
  codeHash: string;
  expiresAt: number;
  attempts: number;
  verifiedProof?: string;
}

@Injectable()
export class RegistrationService {
  private readonly otpStore = new Map<string, EmailOtpState>();

  constructor(
    private readonly config: ConfigService,
    private readonly firebase: FirebaseService,
    private readonly supabase: SupabaseService,
    private readonly audit: AuditService,
    private readonly emailService: EmailService,
  ) {}

  private hashOtp(code: string, email: string): string {
    const secret = this.config.get<string>('smtp.otpSecret') || 'nexora-otp';
    return crypto
      .createHmac('sha256', secret)
      .update(`${email.toLowerCase()}:${code}`)
      .digest('hex');
  }

  async sendEmailOtp(email: string) {
    const cleanEmail = email.trim().toLowerCase();
    const code = String(crypto.randomInt(100000, 999999));
    const state: EmailOtpState = {
      email: cleanEmail,
      codeHash: this.hashOtp(code, cleanEmail),
      expiresAt: Date.now() + 5 * 60 * 1000,
      attempts: 0,
    };
    this.otpStore.set(cleanEmail, state);

    await this.emailService.sendEmailOtp(cleanEmail, code);
    return { sent: true, expiresInSeconds: 300 };
  }

  async verifyEmailOtp(email: string, code: string) {
    const cleanEmail = email.trim().toLowerCase();
    const state = this.otpStore.get(cleanEmail);
    if (!state || state.expiresAt < Date.now() || state.attempts >= 5) {
      throw new BadRequestException('OTP expired or max attempts exceeded. Request a new code.');
    }
    state.attempts += 1;
    const expected = Buffer.from(state.codeHash, 'hex');
    const actual = Buffer.from(this.hashOtp(code.trim(), cleanEmail), 'hex');
    if (expected.length !== actual.length || !crypto.timingSafeEqual(expected, actual)) {
      throw new BadRequestException('Invalid 6-digit OTP.');
    }
    const proof = crypto.randomBytes(24).toString('hex');
    state.verifiedProof = proof;
    return { verified: true, emailProof: proof };
  }

  async submitRegistration(params: {
    firebaseUid?: string;
    role: 'Student' | 'Teacher';
    username: string;
    fullName: string;
    email: string;
    mobileNumber: string;
    emailProof: string;
    enrollmentNumber?: string;
    employeeId?: string;
    programmeId: string;
    branchId: string;
    academicYearId: string;
    semesterNumber?: number;
    division?: string;
  }) {
    const cleanEmail = params.email.trim().toLowerCase();
    const cleanName = params.fullName.trim();
    const cleanPhone = params.mobileNumber.replace(/\D/g, '').replace(/^91(?=\d{10}$)/, '');
    if (!/^[6-9]\d{9}$/.test(cleanPhone)) {
      throw new BadRequestException('Enter a valid 10-digit mobile number.');
    }
    const formattedPhone = `+91${cleanPhone}`;

    const otpState = this.otpStore.get(cleanEmail);
    if (!otpState || otpState.verifiedProof !== params.emailProof) {
      throw new BadRequestException('Verified email proof is required.');
    }

    // 1. Check unique email, mobile_number, username
    const { data: existingUser } = await this.supabase.db
      .from('users')
      .select('id, email, mobile_number, username')
      .or(
        `email.eq.${cleanEmail},mobile_number.eq.${formattedPhone},username.eq.${params.username.trim()}`,
      )
      .maybeSingle();
    if (existingUser) {
      throw new ConflictException(
        'This email, mobile number, or username is already registered.',
      );
    }

    // 2. Check unique full_name and enrollment_number across approved & pending records
    const cleanEnrol = params.enrollmentNumber?.trim().toUpperCase();
    if (cleanEnrol) {
      const { data: existingEnrol } = await this.supabase.db
        .from('student_profiles')
        .select('id')
        .ilike('enrollment_number', cleanEnrol)
        .maybeSingle();
      if (existingEnrol) {
        throw new ConflictException('This enrollment number is already registered.');
      }
    }

    const { data: existingName } = await this.supabase.db
      .from('student_profiles')
      .select('id')
      .ilike('full_name', cleanName)
      .maybeSingle();
    if (existingName) {
      throw new ConflictException('A student with this full name is already registered.');
    }

    const { data: pendingReqs } = await this.supabase.db
      .from('registration_requests')
      .select('payload')
      .eq('status', 'PENDING');
    for (const req of pendingReqs || []) {
      const p = (req as any).payload || {};
      if (String(p.fullName || '').trim().toLowerCase() === cleanName.toLowerCase()) {
        throw new ConflictException('A pending registration with this full name already exists.');
      }
      if (cleanEnrol && String(p.enrollmentNumber || '').trim().toUpperCase() === cleanEnrol) {
        throw new ConflictException('A pending registration with this enrollment number already exists.');
      }
    }

    const uid = params.firebaseUid || `pending_${crypto.randomUUID()}`;
    const { data: newUser, error: userErr } = await this.supabase.db
      .from('users')
      .insert({
        firebase_uid: uid,
        username: params.username.trim(),
        email: cleanEmail,
        mobile_number: formattedPhone,
        email_verified: true,
        mobile_verified: false,
        role: params.role,
        status: 'PENDING',
        must_change_password: true,
      })
      .select('id')
      .single();
    if (userErr || !newUser) {
      throw new ConflictException(userErr?.message || 'Could not create user record.');
    }

    await this.supabase.db.from('registration_requests').insert({
      user_id: newUser.id,
      requested_role: params.role,
      payload: {
        fullName: cleanName,
        mobileNumber: formattedPhone,
        enrollmentNumber: cleanEnrol,
        employeeId: params.employeeId?.trim().toUpperCase(),
        programmeId: params.programmeId,
        branchId: params.branchId,
        academicYearId: params.academicYearId,
        semesterNumber: params.semesterNumber ?? 1,
        division: params.division ?? 'A',
      },
      status: 'PENDING',
    });

    await this.audit.log({
      actorUserId: newUser.id,
      actorRole: params.role,
      action: 'REGISTRATION_SUBMITTED',
      resourceType: 'registration_request',
      resourceId: newUser.id,
    });

    const { data: adminDevices } = await this.supabase.db
      .from('user_devices')
      .select('fcm_token, users!inner(role, status)')
      .eq('users.role', 'Admin')
      .eq('users.status', 'APPROVED');
    const tokens = (adminDevices || []).map((d: any) => d.fcm_token as string);
    if (tokens.length > 0) {
      await this.firebase.sendPushNotification(tokens, {
        title: 'New registration pending approval',
        body: `${cleanName} (${params.role}) requested access.`,
        data: { route: 'Verification Requests' },
      });
    }

    this.otpStore.delete(cleanEmail);
    return { status: 'PENDING', userId: newUser.id };
  }
}
