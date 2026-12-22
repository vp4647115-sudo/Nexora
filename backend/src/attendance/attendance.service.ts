import { BadRequestException, Injectable } from '@nestjs/common';
import { v4 as uuidv4 } from 'uuid';
import { AuthenticatedUser } from '../common/decorators/auth.decorators';
import { GoogleDriveService } from '../integrations/google-drive/google-drive.service';
import {
  AttendanceRowInput,
  GoogleSheetsService,
} from '../integrations/google-sheets/google-sheets.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { AuditService } from '../security/audit.service';

@Injectable()
export class AttendanceService {
  constructor(
    private readonly supabase: SupabaseService,
    private readonly sheets: GoogleSheetsService,
    private readonly drive: GoogleDriveService,
    private readonly audit: AuditService,
  ) {}

  async getOrCreateMonthlySheet(classId: string, monthYear: string): Promise<string> {
    const { data: existing } = await this.supabase.db
      .from('spreadsheet_registry')
      .select('spreadsheet_id')
      .eq('spreadsheet_type', 'ATTENDANCE')
      .eq('class_id', classId)
      .eq('month_year', monthYear)
      .maybeSingle();

    if (existing?.spreadsheet_id) return existing.spreadsheet_id;

    const { data: klass } = await this.supabase.db
      .from('classes')
      .select('semester_number, division, academic_years(label), branches(name)')
      .eq('id', classId)
      .single();
    if (!klass) throw new BadRequestException('Class not found.');

    const monthDate = new Date(`${monthYear}-01T12:00:00Z`);
    const monthName = monthDate.toLocaleString('en-US', { month: 'long', timeZone: 'UTC' });

    const created = await this.sheets.createMonthlyAttendanceSpreadsheet({
      year: (klass as any).academic_years.label,
      branch: (klass as any).branches.name,
      semester: String(klass.semester_number),
      division: klass.division,
      monthName,
    });

    await this.supabase.db.from('spreadsheet_registry').insert({
      spreadsheet_id: created.spreadsheetId,
      spreadsheet_type: 'ATTENDANCE',
      class_id: classId,
      month_year: monthYear,
      drive_folder_id: created.folderId,
      last_synced_at: new Date().toISOString(),
    });

    return created.spreadsheetId;
  }

  async submitAttendance(
    teacher: AuthenticatedUser,
    body: {
      classId: string;
      subject: string;
      date: string;
      lecturePeriod: number;
      entries: Array<{ denId: string; status: 'Present' | 'Absent' }>;
    },
  ) {
    const monthYear = body.date.slice(0, 7);
    const spreadsheetId = await this.getOrCreateMonthlySheet(body.classId, monthYear);

    const { data: students } = await this.supabase.db
      .from('student_profiles')
      .select('den_id, enrollment_number, roll_number, full_name, semester_number, division, branches(name)')
      .in('den_id', body.entries.map((e) => e.denId));

    const byDen = new Map((students || []).map((s: any) => [s.den_id, s]));
    const now = new Date().toISOString();

    const rows: AttendanceRowInput[] = body.entries.map((entry) => {
      const s = byDen.get(entry.denId);
      return {
        recordId: uuidv4(),
        denId: entry.denId,
        enrollmentNumber: s?.enrollment_number || '',
        rollNumber: s?.roll_number || '',
        studentName: s?.full_name || '',
        branch: s?.branches?.name || '',
        semester: String(s?.semester_number || ''),
        division: s?.division || '',
        subject: body.subject,
        date: body.date,
        lecturePeriod: body.lecturePeriod,
        status: entry.status,
        teacherId: teacher.sipId || teacher.id,
        updatedAt: now,
      };
    });

    const result = await this.sheets.upsertAttendanceRows(spreadsheetId, rows);
    await this.audit.log({
      actorUserId: teacher.id,
      actorRole: teacher.role,
      action: 'ATTENDANCE_SUBMITTED',
      resourceType: 'spreadsheet',
      resourceId: spreadsheetId,
      metadata: { subject: body.subject, date: body.date, count: rows.length },
    });
    return { spreadsheetId, ...result };
  }

  async getStudentAttendanceSummary(user: AuthenticatedUser, classId: string, monthYear: string) {
    const { data: reg } = await this.supabase.db
      .from('spreadsheet_registry')
      .select('spreadsheet_id')
      .eq('spreadsheet_type', 'ATTENDANCE')
      .eq('class_id', classId)
      .eq('month_year', monthYear)
      .maybeSingle();

    if (!reg?.spreadsheet_id) {
      return { totalLectures: 0, attendedLectures: 0, percentage: null, subjects: {} };
    }

    const rows = await this.sheets.readDailyAttendance(reg.spreadsheet_id);
    const mine = user.role === 'Student'
      ? rows.filter((r) => r[1] === user.denId)
      : rows;

    const subjects: Record<string, { total: number; present: number; days: Record<string, string> }> = {};
    let total = 0;
    let present = 0;
    for (const r of mine) {
      const sub = r[8];
      const date = r[9];
      const status = r[11];
      total += 1;
      if (status === 'Present') present += 1;
      subjects[sub] ??= { total: 0, present: 0, days: {} };
      subjects[sub].total += 1;
      if (status === 'Present') subjects[sub].present += 1;
      subjects[sub].days[date] = status;
    }

    return {
      totalLectures: total,
      attendedLectures: present,
      absentLectures: total - present,
      percentage: total > 0 ? Math.round((1000 * present) / total) / 10 : null,
      subjects,
    };
  }

  async exportExcel(classId: string, monthYear: string) {
    const spreadsheetId = await this.getOrCreateMonthlySheet(classId, monthYear);
    return this.drive.exportXlsxStream(spreadsheetId);
  }
}
