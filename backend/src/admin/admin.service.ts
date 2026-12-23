import {
  BadRequestException,
  ForbiddenException,
  Injectable,
  NotFoundException,
} from '@nestjs/common';
import * as crypto from 'crypto';
import { AuthenticatedUser } from '../common/decorators/auth.decorators';
import { EmailService } from '../integrations/email/email.service';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { GoogleDriveService } from '../integrations/google-drive/google-drive.service';
import { GoogleSheetsService } from '../integrations/google-sheets/google-sheets.service';
import { RazorpayService } from '../integrations/razorpay/razorpay.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { AuditService } from '../security/audit.service';

@Injectable()
export class AdminService {
  constructor(
    private readonly supabase: SupabaseService,
    private readonly firebase: FirebaseService,
    private readonly drive: GoogleDriveService,
    private readonly sheets: GoogleSheetsService,
    private readonly razorpay: RazorpayService,
    private readonly audit: AuditService,
    private readonly emailService: EmailService,
  ) {}

  async listRegistrations(status = 'PENDING') {
    const { data, error } = await this.supabase.db
      .from('registration_requests')
      .select('*, users!inner(id, firebase_uid, username, email, mobile_number, role, status)')
      .eq('status', status)
      .order('created_at', { ascending: false });
    if (error) throw new BadRequestException(error.message);
    return data || [];
  }

  async reviewRegistration(
    admin: AuthenticatedUser,
    requestId: string,
    approve: boolean,
    rejectionReason?: string,
  ) {
    const { data: reqRow, error } = await this.supabase.db
      .from('registration_requests')
      .select('*, users!inner(id, firebase_uid, username, email, role)')
      .eq('id', requestId)
      .single();
    if (error || !reqRow) throw new NotFoundException('Registration request not found.');
    if (reqRow.status !== 'PENDING') {
      throw new BadRequestException('Registration request has already been reviewed.');
    }

    const p = reqRow.payload as Record<string, any>;
    const newStatus = approve ? 'APPROVED' : 'REJECTED';

    await this.supabase.db
      .from('registration_requests')
      .update({
        status: newStatus,
        reviewed_by: admin.id,
        reviewed_at: new Date().toISOString(),
        rejection_reason: approve ? null : (rejectionReason || 'Rejected by administrator'),
      })
      .eq('id', requestId);

    await this.supabase.db
      .from('users')
      .update({ status: newStatus })
      .eq('id', reqRow.user_id);

    let loginId = '';
    let temporaryPassword = '';
    let emailSent = false;

    if (approve) {
      temporaryPassword = crypto.randomBytes(10).toString('base64url');
      await this.firebase.updatePassword(reqRow.users.firebase_uid, temporaryPassword);

      if (reqRow.requested_role === 'Student') {
        const enrol = String(p.enrollmentNumber || '').toUpperCase();
        const denId = `DEN${enrol}`;
        loginId = denId;
        await this.supabase.db.from('student_profiles').insert({
          user_id: reqRow.user_id,
          den_id: denId,
          enrollment_number: enrol,
          full_name: p.fullName,
          programme_id: p.programmeId,
          branch_id: p.branchId,
          academic_year_id: p.academicYearId,
          semester_number: p.semesterNumber || 1,
          division: p.division || 'A',
        });
        await this.firebase.setUserClaims(reqRow.users.firebase_uid, {
          role: 'Student',
          denId,
        });
      } else if (reqRow.requested_role === 'Teacher') {
        const empId = String(p.employeeId || '').toUpperCase();
        const sipId = `SIP${empId}`;
        loginId = sipId;
        await this.supabase.db.from('teacher_profiles').insert({
          user_id: reqRow.user_id,
          sip_id: sipId,
          employee_id: empId,
          full_name: p.fullName,
          department_id: admin.departmentId || p.branchId,
        });
        await this.firebase.setUserClaims(reqRow.users.firebase_uid, {
          role: 'Teacher',
          sipId,
        });
      }

      emailSent = await this.emailService.sendApprovalCredentials({
        toEmail: reqRow.users.email,
        fullName: p.fullName,
        role: reqRow.requested_role,
        loginId,
        username: reqRow.users.username,
        temporaryPassword,
      });
    }

    // Send approval/rejection notification to user's devices
    const { data: devices } = await this.supabase.db
      .from('user_devices')
      .select('fcm_token')
      .eq('user_id', reqRow.user_id);
    const tokens = (devices || []).map((d: any) => d.fcm_token as string);
    if (tokens.length > 0) {
      await this.firebase.sendPushNotification(tokens, {
        title: approve ? 'NEXORA Account Approved' : 'NEXORA Registration Update',
        body: approve
          ? 'Your account has been approved. You can now sign in to your dashboard.'
          : (rejectionReason || 'Your registration was not approved.'),
      });
    }

    await this.audit.log({
      actorUserId: admin.id,
      actorRole: admin.role,
      action: `REGISTRATION_${newStatus}`,
      resourceType: 'registration_request',
      resourceId: requestId,
    });

    return { id: requestId, status: newStatus, loginId, emailSent };
  }

  async suspendUser(admin: AuthenticatedUser, userId: string, suspend: boolean) {
    if (userId === admin.id) {
      throw new ForbiddenException('Cannot suspend your own account.');
    }
    const { data: target } = await this.supabase.db
      .from('users')
      .select('id, firebase_uid, role')
      .eq('id', userId)
      .single();
    if (!target) throw new NotFoundException('User not found.');
    if (target.role === 'Admin' && !admin.isRootAdmin) {
      throw new ForbiddenException('Only root administrator can suspend admin accounts.');
    }

    const nextStatus = suspend ? 'SUSPENDED' : 'APPROVED';
    await this.supabase.db.from('users').update({ status: nextStatus }).eq('id', userId);
    await this.firebase.setAccountDisabled(target.firebase_uid, suspend);
    await this.audit.log({
      actorUserId: admin.id,
      actorRole: admin.role,
      action: suspend ? 'USER_SUSPENDED' : 'USER_RESTORED',
      resourceType: 'user',
      resourceId: userId,
    });
    return { userId, status: nextStatus };
  }

  async getIntegrationHealth() {
    return {
      supabase: this.supabase.isConfigured ? 'CONNECTED' : 'PENDING',
      firebase: this.firebase.isConfigured ? 'CONNECTED' : 'PENDING',
      googleDrive: this.drive.isConfigured ? 'CONNECTED' : 'PENDING',
      googleSheets: this.sheets.isConfigured ? 'CONNECTED' : 'PENDING',
      razorpay: this.razorpay.isConfigured ? 'CONNECTED' : 'PENDING',
    };
  }

  async getAuditLogs(limit = 50) {
    const { data, error } = await this.supabase.db
      .from('audit_logs')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(limit);
    if (error) throw new BadRequestException(error.message);
    return data || [];
  }
}
