import {
  CanActivate,
  ExecutionContext,
  ForbiddenException,
  Injectable,
  UnauthorizedException,
} from '@nestjs/common';
import { Reflector } from '@nestjs/core';
import { AuthenticatedUser, NexoraRole, ROLES_KEY } from '../common/decorators/auth.decorators';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';

@Injectable()
export class FirebaseAuthGuard implements CanActivate {
  constructor(
    private readonly firebase: FirebaseService,
    private readonly supabase: SupabaseService,
  ) {}

  async canActivate(context: ExecutionContext): Promise<boolean> {
    const req = context.switchToHttp().getRequest();
    const authHeader: string | undefined = req.headers['authorization'];
    if (!authHeader?.startsWith('Bearer ')) {
      throw new UnauthorizedException('Missing Firebase Bearer token.');
    }
    const token = authHeader.slice(7).trim();
    const decoded = await this.firebase.verifyIdToken(token).catch(() => {
      throw new UnauthorizedException('Invalid or expired Firebase token.');
    });

    const { data: user, error } = await this.supabase.db
      .from('users')
      .select('id, firebase_uid, username, email, role, status, mfa_enabled')
      .eq('firebase_uid', decoded.uid)
      .single();

    if (error || !user) {
      throw new UnauthorizedException('User account not found.');
    }
    if (user.status !== 'APPROVED') {
      throw new ForbiddenException(`Account status is ${user.status}. Approval required.`);
    }

    const enriched: AuthenticatedUser = {
      id: user.id,
      firebaseUid: user.firebase_uid,
      username: user.username,
      email: user.email,
      role: user.role as NexoraRole,
      status: user.status,
      mfaEnabled: user.mfa_enabled,
    };

    if (user.role === 'Student') {
      const { data: sp } = await this.supabase.db
        .from('student_profiles')
        .select('id, den_id')
        .eq('user_id', user.id)
        .single();
      enriched.profileId = sp?.id ?? null;
      enriched.denId = sp?.den_id ?? null;
    } else if (user.role === 'Teacher') {
      const { data: tp } = await this.supabase.db
        .from('teacher_profiles')
        .select('id, sip_id, department_id')
        .eq('user_id', user.id)
        .single();
      enriched.profileId = tp?.id ?? null;
      enriched.sipId = tp?.sip_id ?? null;
      enriched.departmentId = tp?.department_id ?? null;
    } else if (user.role === 'Admin') {
      const { data: ap } = await this.supabase.db
        .from('admin_profiles')
        .select('id, admin_id, department_id, is_root_admin')
        .eq('user_id', user.id)
        .single();
      enriched.profileId = ap?.id ?? null;
      enriched.adminId = ap?.admin_id ?? null;
      enriched.departmentId = ap?.department_id ?? null;
      enriched.isRootAdmin = ap?.is_root_admin ?? false;
    }

    req.user = enriched;
    return true;
  }
}

@Injectable()
export class RolesGuard implements CanActivate {
  constructor(private readonly reflector: Reflector) {}

  canActivate(context: ExecutionContext): boolean {
    const required = this.reflector.getAllAndOverride<NexoraRole[]>(ROLES_KEY, [
      context.getHandler(),
      context.getClass(),
    ]);
    if (!required || required.length === 0) return true;
    const req = context.switchToHttp().getRequest();
    const user: AuthenticatedUser | undefined = req.user;
    if (!user || !required.includes(user.role)) {
      throw new ForbiddenException('Insufficient role permissions.');
    }
    return true;
  }
}
