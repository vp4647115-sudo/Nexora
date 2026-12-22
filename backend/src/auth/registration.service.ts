import {
  BadRequestException,
  ConflictException,
  Injectable,
  Logger,
} from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import * as nodemailer from 'nodemailer';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { AuditService } from '../security/audit.service';

interface EmailOtpState {
  email: string;
  firebaseUid: string;
  codeHash: string;
  expiresAt: number;
  attempts: number;
  verifiedProof?: string;
}

@Injectable()
export class RegistrationService {
  private readonly logger = new Logger(RegistrationService.name);
  private readonly otpStore = new Map<string, EmailOtpState>();

  constructor(
    private readonly config: ConfigService,
    private readonly firebase: FirebaseService,
    private readonly supabase: SupabaseService,
    private readonly audit: AuditService,
  ) {}

  private hashOtp(code: string, email: string): string {
    const secret = this.config.get<string>('smtp.otpSecret') || 'nexora-otp';
    return crypto
      .createHmac('sha256', secret)
      .update(`${email.toLowerCase()}:${code}`)
      .digest('hex');
  }

  async sendEmailOtp(firebaseIdToken: string, email: string) {
    const decoded = await this.firebase.verifyIdToken(firebaseIdToken);
    if (!decoded.phone_number) {
      throw new BadRequestException('Verify your mobile number via Firebase SMS OTP first.');
    }
    const cleanEmail = email.trim().toLowerCase();
    const code = String(crypto.randomInt(100000, 999999));
    const state: EmailOtpState = {
      email: cleanEmail,
      firebaseUid: decoded.uid,
      codeHash: this.hashOtp(code, cleanEmail),
      expiresAt: Date.now() + 5 * 60 * 1000,
      attempts: 0,
    };
    this.otpStore.set(`${decoded.uid}:${cleanEmail}`, state);

    const smtpHost = this.config.get<string>('smtp.host');
    const smtpUser = this.config.get<string>('smtp.user');
    const smtpPass = this.config.get<string>('smtp.password');
    if (smtpHost && smtpUser && smtpPass && !smtpPass.includes('replace-with')) {
      const transporter = nodemailer.createTransport({
        host: smtpHost,
        port: this.config.get<number>('smtp.port') || 587,
        secure: false,
        auth: { user: smtpUser, pass: smtpPass },
      });
      await transporter.sendMail({
        from: `"${this.config.get<string>('smtp.fromName')}" <${smtpUser}>`,
        to: cleanEmail,
        subject: 'NEXORA ERP · Email Verification OTP',
        text: `Your NEXORA ERP verification code is ${code}. Valid for 5 minutes.`,
      });
    } else {
      this.logger.warn(`SMTP not configured; OTP generated for ${cleanEmail} (dev/staging only).`);
    }
    return { sent: true, expiresInSeconds: 300 };
  }

  async verifyEmailOtp(firebaseIdToken: string, email: string, code: string) {
    const decoded = await this.firebase.verifyIdToken(firebaseIdToken);
    const cleanEmail = email.trim().toLowerCase();
    const key = `${decoded.uid}:${cleanEmail}`;
    const state = this.otpStore.get(key);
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
    firebaseIdToken: string;
    role: 'Student' | 'Teacher';
    username: string;
    fullName: string;
    email: string;
    emailProof: string;
    enrollmentNumber?: string;
    employeeId?: string;
    programmeId: string;
    branchId: string;
    academicYearId: string;
    semesterNumber?: number;
    division?: string;
  }) {
    const decoded = await this.firebase.verifyIdToken(params.firebaseIdToken);
    if (!decoded.phone_number) {
      throw new BadRequestException('Verified Firebase mobile number is required.');
    }
    const cleanEmail = params.email.trim().toLowerCase();
    const otpState = this.otpStore.get(`${decoded.uid}:${cleanEmail}`);
    if (!otpState || otpState.verifiedProof !== params.emailProof) {
      throw new BadRequestException('Verified email proof is required.');
    }

    const { data: existing } = await this.supabase.db
      .from('users')
      .select('id')
      .or(
        `firebase_uid.eq.${decoded.uid},email.eq.${cleanEmail},mobile_number.eq.${decoded.phone_number},username.eq.${params.username.trim()}`,
      )
      .maybeSingle();
    if (existing) {
      throw new ConflictException('Account with these contact details or username already exists.');
    }

    const { data: newUser, error: userErr } = await this.supabase.db
      .from('users')
      .insert({
        firebase_uid: decoded.uid,
        username: params.username.trim(),
        email: cleanEmail,
        mobile_number: decoded.phone_number,
        email_verified: true,
        mobile_verified: true,
        role: params.role,
        status: 'PENDING',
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
        fullName: params.fullName.trim(),
        enrollmentNumber: params.enrollmentNumber?.trim(),
        employeeId: params.employeeId?.trim(),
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

    // Notify Admins via FCM if configured
    const { data: adminDevices } = await this.supabase.db
      .from('user_devices')
      .select('fcm_token, users!inner(role, status)')
      .eq('users.role', 'Admin')
      .eq('users.status', 'APPROVED');
    const tokens = (adminDevices || []).map((d: any) => d.fcm_token as string);
    if (tokens.length > 0) {
      await this.firebase.sendPushNotification(tokens, {
        title: 'New registration pending approval',
        body: `${params.fullName.trim()} (${params.role}) requested access.`,
        data: { route: 'Verification Requests' },
      });
    }

    this.otpStore.delete(`${decoded.uid}:${cleanEmail}`);
    return { status: 'PENDING', userId: newUser.id };
  }
}
