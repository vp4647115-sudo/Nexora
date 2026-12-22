import { createParamDecorator, ExecutionContext, SetMetadata } from '@nestjs/common';

export type NexoraRole = 'Student' | 'Teacher' | 'Admin' | 'Parent';

export interface AuthenticatedUser {
  id: string;
  firebaseUid: string;
  username: string;
  email: string;
  role: NexoraRole;
  status: string;
  mfaEnabled: boolean;
  isRootAdmin?: boolean;
  departmentId?: string | null;
  profileId?: string | null;
  denId?: string | null;
  sipId?: string | null;
  adminId?: string | null;
}

export const ROLES_KEY = 'nexora_roles';
export const Roles = (...roles: NexoraRole[]) => SetMetadata(ROLES_KEY, roles);

export const CurrentUser = createParamDecorator(
  (_data: unknown, ctx: ExecutionContext): AuthenticatedUser => {
    const req = ctx.switchToHttp().getRequest();
    return req.user;
  },
);
