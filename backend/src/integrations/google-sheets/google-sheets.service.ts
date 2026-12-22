import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { google, sheets_v4, drive_v3 } from 'googleapis';
import { GoogleDriveService } from '../google-drive/google-drive.service';

export interface AttendanceRowInput {
  recordId: string;
  denId: string;
  enrollmentNumber: string;
  rollNumber: string;
  studentName: string;
  branch: string;
  semester: string;
  division: string;
  subject: string;
  date: string;
  lecturePeriod: number;
  status: 'Present' | 'Absent';
  teacherId: string;
  updatedAt: string;
}

@Injectable()
export class GoogleSheetsService {
  private readonly logger = new Logger(GoogleSheetsService.name);
  private sheets: sheets_v4.Sheets | null = null;
  private drive: drive_v3.Drive | null = null;

  constructor(
    private readonly config: ConfigService,
    private readonly driveService: GoogleDriveService,
  ) {
    const clientId = this.config.get<string>('google.clientId');
    const clientSecret = this.config.get<string>('google.clientSecret');
    const refreshToken = this.config.get<string>('google.refreshToken');

    if (clientId && clientSecret && refreshToken && !refreshToken.includes('replace-with')) {
      const oauth2 = new google.auth.OAuth2(clientId, clientSecret);
      oauth2.setCredentials({ refresh_token: refreshToken });
      this.sheets = google.sheets({ version: 'v4', auth: oauth2 });
      this.drive = google.drive({ version: 'v3', auth: oauth2 });
    } else {
      this.logger.warn('Google Sheets OAuth credentials not configured.');
    }
  }

  get isConfigured(): boolean {
    return this.sheets !== null && this.drive !== null;
  }

  async createMonthlyAttendanceSpreadsheet(params: {
    year: string;
    branch: string;
    semester: string;
    division: string;
    monthName: string;
  }): Promise<{ spreadsheetId: string; folderId: string }> {
    if (!this.sheets || !this.drive) {
      throw new Error('Google Sheets is not configured.');
    }
    const folderId = await this.driveService.ensureAcademicAttendanceFolder({
      year: params.year,
      branch: params.branch,
      semester: params.semester,
      division: params.division,
    });

    const created = await this.sheets.spreadsheets.create({
      requestBody: {
        properties: { title: params.monthName },
        sheets: [
          { properties: { title: 'Daily Attendance' } },
          { properties: { title: 'Monthly Summary' } },
          { properties: { title: 'Subject Summary' } },
        ],
      },
    });
    const spreadsheetId = created.data.spreadsheetId!;

    // Move into NEXORA ERP/Academic Records/.../Attendance/<Month>
    const file = await this.drive.files.get({ fileId: spreadsheetId, fields: 'parents' });
    const prevParents = (file.data.parents || []).join(',');
    await this.drive.files.update({
      fileId: spreadsheetId,
      addParents: folderId,
      removeParents: prevParents,
    });

    const headers = [
      'Record ID',
      'Student DENID',
      'Enrollment number',
      'Roll number',
      'Student name',
      'Branch',
      'Semester',
      'Division',
      'Subject',
      'Date',
      'Lecture period',
      'Attendance status',
      'Teacher ID',
      'Updated timestamp',
    ];
    await this.sheets.spreadsheets.values.update({
      spreadsheetId,
      range: "'Daily Attendance'!A1:N1",
      valueInputOption: 'RAW',
      requestBody: { values: [headers] },
    });

    return { spreadsheetId, folderId };
  }

  async upsertAttendanceRows(
    spreadsheetId: string,
    rows: AttendanceRowInput[],
  ): Promise<{ inserted: number; updated: number }> {
    if (!this.sheets) throw new Error('Google Sheets is not configured.');
    const existingRes = await this.sheets.spreadsheets.values.get({
      spreadsheetId,
      range: "'Daily Attendance'!A2:N",
    });
    const existing = existingRes.data.values || [];
    const indexByComposite = new Map<string, number>();
    existing.forEach((r, idx) => {
      const key = `${r[1]}|${r[8]}|${r[9]}|${r[10]}`;
      indexByComposite.set(key, idx + 2);
    });

    const toAppend: unknown[][] = [];
    const batchUpdates: sheets_v4.Schema$ValueRange[] = [];

    for (const row of rows) {
      const values = [
        row.recordId,
        row.denId,
        row.enrollmentNumber,
        row.rollNumber,
        row.studentName,
        row.branch,
        row.semester,
        row.division,
        row.subject,
        row.date,
        String(row.lecturePeriod),
        row.status,
        row.teacherId,
        row.updatedAt,
      ];
      const composite = `${row.denId}|${row.subject}|${row.date}|${row.lecturePeriod}`;
      const existingRowNum = indexByComposite.get(composite);
      if (existingRowNum) {
        batchUpdates.push({
          range: `'Daily Attendance'!A${existingRowNum}:N${existingRowNum}`,
          values: [values],
        });
      } else {
        toAppend.push(values);
      }
    }

    if (batchUpdates.length > 0) {
      await this.sheets.spreadsheets.values.batchUpdate({
        spreadsheetId,
        requestBody: { valueInputOption: 'RAW', data: batchUpdates },
      });
    }
    if (toAppend.length > 0) {
      await this.sheets.spreadsheets.values.append({
        spreadsheetId,
        range: "'Daily Attendance'!A:N",
        valueInputOption: 'RAW',
        requestBody: { values: toAppend },
      });
    }
    return { inserted: toAppend.length, updated: batchUpdates.length };
  }

  async readDailyAttendance(spreadsheetId: string): Promise<string[][]> {
    if (!this.sheets) throw new Error('Google Sheets is not configured.');
    const res = await this.sheets.spreadsheets.values.get({
      spreadsheetId,
      range: "'Daily Attendance'!A2:N",
    });
    return (res.data.values as string[][]) || [];
  }

  async writeMarksRows(
    spreadsheetId: string,
    tabName: string,
    rows: (string | number)[][],
  ): Promise<void> {
    if (!this.sheets) throw new Error('Google Sheets is not configured.');
    await this.sheets.spreadsheets.values.append({
      spreadsheetId,
      range: `'${tabName}'!A:Z`,
      valueInputOption: 'RAW',
      requestBody: { values: rows },
    });
  }

  async readMarksRows(spreadsheetId: string, tabName: string): Promise<string[][]> {
    if (!this.sheets) throw new Error('Google Sheets is not configured.');
    const res = await this.sheets.spreadsheets.values.get({
      spreadsheetId,
      range: `'${tabName}'!A2:Z`,
    });
    return (res.data.values as string[][]) || [];
  }
}
