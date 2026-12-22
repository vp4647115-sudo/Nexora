import { BadRequestException, Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsArray, IsBoolean, IsInt, IsNotEmpty, IsString, Max, Min } from 'class-validator';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { GoogleSheetsService } from '../integrations/google-sheets/google-sheets.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';
import { AuditService } from '../security/audit.service';

const QUESTION_LIMITS = [2, 2, 4, 2, 4, 2, 4, 2, 4, 4];

class PublishMarksDto {
  @IsString() @IsNotEmpty() classId: string;
  @IsString() @IsNotEmpty() subject: string;
  @IsString() @IsNotEmpty() examType: string;
  @IsInt() @Min(1) @Max(4) unit: number;
  @IsString() @IsNotEmpty() denId: string;
  @IsArray() questionMarks: number[];
  @IsBoolean() publish: boolean;
}

@ApiTags('Marks')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('marks')
export class MarksController {
  constructor(
    private readonly sheets: GoogleSheetsService,
    private readonly supabase: SupabaseService,
    private readonly audit: AuditService,
  ) {}

  @Post('publish')
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Validate 10-question (30-mark) scores and write to Google Sheets' })
  async publish(@CurrentUser() user: AuthenticatedUser, @Body() dto: PublishMarksDto) {
    if (dto.questionMarks.length !== 10) {
      throw new BadRequestException('Exactly 10 question marks are required.');
    }
    for (let i = 0; i < 10; i++) {
      const m = dto.questionMarks[i];
      if (!Number.isInteger(m) || m < 0 || m > QUESTION_LIMITS[i]) {
        throw new BadRequestException(`Question ${i + 1} must be between 0 and ${QUESTION_LIMITS[i]}.`);
      }
    }
    const total = dto.questionMarks.reduce((a, b) => a + b, 0);
    const { data: reg } = await this.supabase.db
      .from('spreadsheet_registry')
      .select('spreadsheet_id')
      .eq('spreadsheet_type', 'MARKS')
      .eq('class_id', dto.classId)
      .maybeSingle();

    if (!reg?.spreadsheet_id) {
      throw new BadRequestException('Marks spreadsheet is not registered for this class.');
    }

    await this.sheets.writeMarksRows(reg.spreadsheet_id, dto.examType, [
      [
        dto.denId,
        dto.subject,
        `Unit ${dto.unit}`,
        ...dto.questionMarks,
        total,
        dto.publish ? 'PUBLISHED' : 'DRAFT',
        user.sipId || user.id,
        new Date().toISOString(),
      ],
    ]);

    await this.audit.log({
      actorUserId: user.id,
      actorRole: user.role,
      action: dto.publish ? 'MARKS_PUBLISHED' : 'MARKS_DRAFT_SAVED',
      resourceType: 'marks',
      resourceId: dto.denId,
      metadata: { subject: dto.subject, unit: dto.unit, total },
    });

    return { saved: true, total, status: dto.publish ? 'PUBLISHED' : 'DRAFT' };
  }

  @Get('results')
  @ApiOperation({ summary: 'Read published marks from Google Sheets (students see own published only)' })
  async results(
    @CurrentUser() user: AuthenticatedUser,
    @Query('classId') classId: string,
    @Query('examType') examType = 'Class test',
  ) {
    const { data: reg } = await this.supabase.db
      .from('spreadsheet_registry')
      .select('spreadsheet_id')
      .eq('spreadsheet_type', 'MARKS')
      .eq('class_id', classId)
      .maybeSingle();

    if (!reg?.spreadsheet_id) return { rows: [] };
    const rows = await this.sheets.readMarksRows(reg.spreadsheet_id, examType);
    const filtered = user.role === 'Student'
      ? rows.filter((r) => r[0] === user.denId && r[14] === 'PUBLISHED')
      : rows;
    return { rows: filtered };
  }
}
