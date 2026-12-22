import { Body, Controller, Get, Param, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsInt, IsNotEmpty, IsOptional, IsString, Max, Min } from 'class-validator';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { GoogleDriveService } from '../integrations/google-drive/google-drive.service';
import { GoogleSheetsService } from '../integrations/google-sheets/google-sheets.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';

class CreateAssignmentDto {
  @IsString() @IsNotEmpty() class_id: string;
  @IsString() @IsNotEmpty() subject_id: string;
  @IsString() @IsNotEmpty() title: string;
  @IsInt() @Min(1) @Max(6) unit_number: number;
  @IsString() @IsNotEmpty() instructions: string;
  @IsString() @IsNotEmpty() due_date: string;
  @IsOptional() @IsString() attachment_drive_id?: string;
}

class CreateExaminationDto {
  @IsString() @IsNotEmpty() class_id: string;
  @IsString() @IsNotEmpty() subject_id: string;
  @IsString() @IsNotEmpty() exam_type: string;
  @IsString() @IsNotEmpty() exam_date: string;
  @IsString() @IsNotEmpty() start_time: string;
  @IsString() @IsNotEmpty() venue: string;
  @IsOptional() @IsString() instructions?: string;
  @IsOptional() @IsInt() @Min(1) @Max(200) max_marks?: number;
}

@ApiTags('Students')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Roles('Student')
@Controller('students')
export class StudentsController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get('dashboard')
  @ApiOperation({ summary: 'Get authenticated student profile, fee plan, assignments, and upcoming tests' })
  async dashboard(@CurrentUser() user: AuthenticatedUser) {
    const { data: profile } = await this.supabase.db
      .from('student_profiles')
      .select('*, branches(name), programmes(name), academic_years(label)')
      .eq('user_id', user.id)
      .single();

    const { data: feePlans } = await this.supabase.db
      .from('student_fee_plans')
      .select('*, fee_installments(*)')
      .eq('student_id', user.profileId);

    return { profile, feePlans: feePlans || [] };
  }
}

@ApiTags('Teachers')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Roles('Teacher', 'Admin')
@Controller('teachers')
export class TeachersController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get('classes')
  @ApiOperation({ summary: 'List classes and subjects assigned to teacher' })
  async classes(@CurrentUser() user: AuthenticatedUser) {
    const { data } = await this.supabase.db
      .from('teacher_subject_assignments')
      .select('*, classes(*), subjects(*)')
      .eq('teacher_id', user.profileId);
    return data || [];
  }

  @Get('directory')
  @ApiOperation({ summary: 'List approved students in assigned classes' })
  async directory(@Query('classId') classId?: string) {
    const query = this.supabase.db
      .from('student_enrollments')
      .select('*, student_profiles(*)')
      .eq('status', 'ACTIVE');
    const { data } = classId ? await query.eq('class_id', classId) : await query.limit(100);
    return data || [];
  }
}

@ApiTags('Assignments')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('assignments')
export class AssignmentsController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get()
  @ApiOperation({ summary: 'List assignments for class' })
  async list(@Query('classId') classId?: string) {
    const query = this.supabase.db.from('assignments').select('*').order('due_date');
    const { data } = classId ? await query.eq('class_id', classId) : await query.limit(50);
    return data || [];
  }

  @Post()
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Create assignment' })
  async create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateAssignmentDto) {
    const { data } = await this.supabase.db
      .from('assignments')
      .insert({
        class_id: dto.class_id,
        subject_id: dto.subject_id,
        title: dto.title,
        unit_number: dto.unit_number,
        instructions: dto.instructions,
        due_date: dto.due_date,
        attachment_drive_id: dto.attachment_drive_id ?? null,
        teacher_id: user.profileId,
      })
      .select('*')
      .single();
    return data;
  }

  @Post(':id/submit')
  @Roles('Student')
  @ApiOperation({ summary: 'Submit student assignment answer or Drive attachment' })
  async submit(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') assignmentId: string,
    @Body() body: { answerText?: string; attachmentDriveId?: string },
  ) {
    const { data } = await this.supabase.db
      .from('assignment_submissions')
      .upsert(
        {
          assignment_id: assignmentId,
          student_id: user.profileId,
          answer_text: body.answerText ?? null,
          attachment_drive_id: body.attachmentDriveId ?? null,
          status: 'SUBMITTED',
        },
        { onConflict: 'assignment_id,student_id' },
      )
      .select('*')
      .single();
    return data;
  }

  @Post('submissions/:id/evaluate')
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Evaluate student assignment submission' })
  async evaluate(
    @Param('id') submissionId: string,
    @Body() body: { feedback: string; marksAwarded?: number },
  ) {
    const { data } = await this.supabase.db
      .from('assignment_submissions')
      .update({
        feedback: body.feedback,
        marks_awarded: body.marksAwarded ?? null,
        status: 'REVIEWED',
        reviewed_at: new Date().toISOString(),
      })
      .eq('id', submissionId)
      .select('*')
      .single();
    return data;
  }
}

@ApiTags('Timetable')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard)
@Controller('timetable')
export class TimetableController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get()
  @ApiOperation({ summary: 'Fetch class timetable' })
  async get(@Query('classId') classId?: string) {
    const query = this.supabase.db.from('timetables').select('*, subjects(name)').order('lecture_period');
    const { data } = classId ? await query.eq('class_id', classId) : await query.limit(100);
    return data || [];
  }
}

@ApiTags('Examinations')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('examinations')
export class ExaminationsController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get()
  @ApiOperation({ summary: 'List scheduled examinations' })
  async list(@Query('classId') classId?: string) {
    const query = this.supabase.db.from('examinations').select('*, subjects(name)').order('exam_date');
    const { data } = classId ? await query.eq('class_id', classId) : await query.limit(50);
    return data || [];
  }

  @Post()
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Schedule new examination' })
  async create(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateExaminationDto) {
    const { data } = await this.supabase.db
      .from('examinations')
      .insert({
        class_id: dto.class_id,
        subject_id: dto.subject_id,
        exam_type: dto.exam_type,
        exam_date: dto.exam_date,
        start_time: dto.start_time,
        venue: dto.venue,
        instructions: dto.instructions ?? null,
        max_marks: dto.max_marks ?? 30,
        created_by: user.id,
      })
      .select('*')
      .single();
    return data;
  }
}

@ApiTags('Reports')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Roles('Teacher', 'Admin')
@Controller('reports')
export class ReportsController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get('overview')
  @ApiOperation({ summary: 'Academic and financial overview metrics' })
  async overview() {
    const [{ count: students }, { count: teachers }, { count: pending }] = await Promise.all([
      this.supabase.db.from('student_profiles').select('*', { count: 'exact', head: true }),
      this.supabase.db.from('teacher_profiles').select('*', { count: 'exact', head: true }),
      this.supabase.db
        .from('registration_requests')
        .select('*', { count: 'exact', head: true })
        .eq('status', 'PENDING'),
    ]);
    return { students: students || 0, teachers: teachers || 0, pendingApprovals: pending || 0 };
  }
}

@ApiTags('Synchronization')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('synchronization')
export class SynchronizationController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get('jobs')
  @Roles('Admin')
  @ApiOperation({ summary: 'Inspect background synchronization jobs' })
  async jobs() {
    const { data } = await this.supabase.db
      .from('synchronization_jobs')
      .select('*')
      .order('created_at', { ascending: false })
      .limit(50);
    return data || [];
  }
}

@ApiTags('Integrations')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Roles('Admin')
@Controller('integrations')
export class IntegrationsController {
  constructor(
    private readonly drive: GoogleDriveService,
    private readonly sheets: GoogleSheetsService,
  ) {}

  @Post('google-drive/initialize')
  @ApiOperation({ summary: 'Create standard NEXORA ERP folder hierarchy in authorized Google Drive' })
  async initDrive() {
    return this.drive.ensureHierarchy();
  }

  @Get('status')
  @ApiOperation({ summary: 'Check Google Drive and Sheets configuration status' })
  status() {
    return {
      googleDrive: this.drive.isConfigured,
      googleSheets: this.sheets.isConfigured,
    };
  }
}
