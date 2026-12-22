import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import { AuthenticatedUser } from '../common/decorators/auth.decorators';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { AuditService } from '../security/audit.service';

@Injectable()
export class AuthService {
  constructor(
    private readonly supabase: SupabaseService,
    private readonly firebase: FirebaseService,
    private readonly audit: AuditService,
  ) {}

  /**
   * Resolves a Student DENID/username, Teacher SIP ID/username, or Admin ID
   * to their registered email so the Flutter client can sign in via Firebase Auth.
   */
  async resolveIdentifier(role: string, identifier: string): Promise<{ email: string }> {
    const clean = identifier.trim();
    if (!clean) throw new BadRequestException('Identifier is required.');

    if (role === 'Student') {
      const { data: sp } = await this.supabase.db
        .from('student_profiles')
        .select('user_id')
        .ilike('den_id', clean)
        .maybeSingle();
      if (sp?.user_id) {
        const { data: u } = await this.supabase.db
          .from('users')
          .select('email, status')
          .eq('id', sp.user_id)
          .single();
        if (!u) throw new NotFoundException('Account not found.');
        if (u.status !== 'APPROVED') {
          throw new ForbiddenException(`Account status is ${u.status}. Approval required.`);
        }
        return { email: u.email };
      }
    } else if (role === 'Teacher') {
      const { data: tp } = await this.supabase.db
        .from('teacher_profiles')
        .select('user_id')
        .ilike('sip_id', clean)
        .maybeSingle();
      if (tp?.user_id) {
        const { data: u } = await this.supabase.db
          .from('users')
          .select('email, status')
          .eq('id', tp.user_id)
          .single();
        if (!u) throw new NotFoundException('Account not found.');
        if (u.status !== 'APPROVED') {
          throw new ForbiddenException(`Account status is ${u.status}.`);
        }
        return { email: u.email };
      }
    } else if (role === 'Admin') {
      const { data: ap } = await this.supabase.db
        .from('admin_profiles')
        .select('user_id')
        .ilike('admin_id', clean)
        .maybeSingle();
      if (ap?.user_id) {
        const { data: u } = await this.supabase.db
          .from('users')
          .select('email, status')
          .eq('id', ap.user_id)
          .single();
        if (!u) throw new NotFoundException('Account not found.');
        if (u.status !== 'APPROVED') {
          throw new ForbiddenException(`Account status is ${u.status}.`);
        }
        return { email: u.email };
      }
    }

    // Fallback: resolve by username within the requested role
    const { data: byUsername } = await this.supabase.db
      .from('users')
      .select('email, status')
      .ilike('username', clean)
      .eq('role', role)
      .maybeSingle();

    if (!byUsername) {
      throw new NotFoundException('Check your role, ID and password.');
    }
    if (byUsername.status !== 'APPROVED') {
      throw new ForbiddenException(`Account status is ${byUsername.status}.`);
    }
    return { email: byUsername.email };
  }

  async registerDevice(
    user: AuthenticatedUser,
    body: { fcmToken: string; deviceId: string; appVersion?: string },
  ) {
    await this.supabase.db.from('user_devices').upsert(
      {
        user_id: user.id,
        fcm_token: body.fcmToken,
        device_id: body.deviceId,
        platform: 'android',
        app_version: body.appVersion ?? null,
        last_active_at: new Date().toISOString(),
      },
      { onConflict: 'fcm_token' },
    );
    return { registered: true };
  }

  async logout(user: AuthenticatedUser) {
    await this.firebase.revokeTokens(user.firebaseUid);
    await this.audit.log({
      actorUserId: user.id,
      actorRole: user.role,
      action: 'LOGOUT',
      resourceType: 'user',
      resourceId: user.id,
    });
    return { loggedOut: true };
  }
}
