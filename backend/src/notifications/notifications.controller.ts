import { Body, Controller, ForbiddenException, Get, Param, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsIn, IsNotEmpty, IsOptional, IsString } from 'class-validator';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';

class SendNotificationDto {
  @IsString() @IsNotEmpty() title: string;
  @IsString() @IsNotEmpty() body: string;
  @IsString() @IsNotEmpty() category: string;
  @IsIn(['USER', 'CLASS', 'DEPARTMENT', 'INSTITUTION'])
  audienceType: 'USER' | 'CLASS' | 'DEPARTMENT' | 'INSTITUTION';
  @IsOptional() @IsString() targetClassId?: string;
  @IsOptional() @IsString() targetDepartmentId?: string;
  @IsOptional() @IsString() deepLink?: string;
}

@ApiTags('Notifications')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('notifications')
export class NotificationsController {
  constructor(
    private readonly supabase: SupabaseService,
    private readonly firebase: FirebaseService,
  ) {}

  @Post('send')
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Send push notification via FCM and persist history in Supabase' })
  async send(@CurrentUser() user: AuthenticatedUser, @Body() dto: SendNotificationDto) {
    if (dto.audienceType === 'INSTITUTION' && user.role === 'Teacher') {
      const { data: tp } = await this.supabase.db
        .from('teacher_profiles')
        .select('can_notify_all_students')
        .eq('id', user.profileId)
        .single();
      if (!tp?.can_notify_all_students) {
        throw new ForbiddenException(
          'Teachers require explicit permission to notify the entire institution.',
        );
      }
    }

    const { data: notif } = await this.supabase.db
      .from('notifications')
      .insert({
        title: dto.title,
        body: dto.body,
        category: dto.category,
        audience_type: dto.audienceType,
        target_class_id: dto.targetClassId || null,
        target_department_id: dto.targetDepartmentId || null,
        deep_link: dto.deepLink || null,
        created_by: user.id,
      })
      .select('*')
      .single();

    let tokens: string[] = [];
    if (dto.audienceType === 'CLASS' && dto.targetClassId) {
      const { data: enrolled } = await this.supabase.db
        .from('student_enrollments')
        .select('student_profiles!inner(user_id)')
        .eq('class_id', dto.targetClassId);
      const userIds = (enrolled || []).map((e: any) => e.student_profiles.user_id);
      if (userIds.length > 0) {
        const { data: devices } = await this.supabase.db
          .from('user_devices')
          .select('fcm_token')
          .in('user_id', userIds);
        tokens = (devices || []).map((d: any) => d.fcm_token as string);
      }
    } else {
      const { data: devices } = await this.supabase.db
        .from('user_devices')
        .select('fcm_token');
      tokens = (devices || []).map((d: any) => d.fcm_token as string);
    }

    const pushResult = await this.firebase.sendPushNotification(tokens, {
      title: dto.title,
      body: dto.body,
      data: { notificationId: notif?.id || '', deepLink: dto.deepLink || 'Notices' },
    });

    return { notification: notif, pushResult };
  }

  @Get()
  @ApiOperation({ summary: 'List notifications with read/unread status for current user' })
  async list(@CurrentUser() user: AuthenticatedUser) {
    const { data: list } = await this.supabase.db
      .from('notifications')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(50);

    const { data: reads } = await this.supabase.db
      .from('notification_reads')
      .select('notification_id')
      .eq('user_id', user.id);

    const readSet = new Set((reads || []).map((r: any) => r.notification_id));
    return (list || []).map((n: any) => ({ ...n, isRead: readSet.has(n.id) }));
  }

  @Post(':id/read')
  @ApiOperation({ summary: 'Mark notification as read' })
  async markRead(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    await this.supabase.db.from('notification_reads').upsert(
      { notification_id: id, user_id: user.id },
      { onConflict: 'notification_id,user_id' },
    );
    return { read: true };
  }
}
