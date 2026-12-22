import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { google, drive_v3 } from 'googleapis';
import { Readable } from 'stream';

export const NEXORA_DRIVE_FOLDERS = [
  'Academic Records',
  'Student documents',
  'Teacher documents',
  'Profile images',
  'Study resources',
  'PDF notes',
  'Assignments',
  'Assignment submissions',
  'Certificates',
  'Payment receipts',
  'Reports',
  'Images',
  'Videos',
  'Backups',
] as const;

@Injectable()
export class GoogleDriveService {
  private readonly logger = new Logger(GoogleDriveService.name);
  private drive: drive_v3.Drive | null = null;
  private rootFolderId: string | null = null;

  constructor(private readonly config: ConfigService) {
    const clientId = this.config.get<string>('google.clientId');
    const clientSecret = this.config.get<string>('google.clientSecret');
    const refreshToken = this.config.get<string>('google.refreshToken');

    if (clientId && clientSecret && refreshToken && !refreshToken.includes('replace-with')) {
      const oauth2 = new google.auth.OAuth2(clientId, clientSecret);
      oauth2.setCredentials({ refresh_token: refreshToken });
      this.drive = google.drive({ version: 'v3', auth: oauth2 });
      this.rootFolderId = this.config.get<string>('google.driveRootFolderId') || null;
    } else {
      this.logger.warn('Google Drive OAuth credentials not configured.');
    }
  }

  get isConfigured(): boolean {
    return this.drive !== null;
  }

  async ensureFolder(name: string, parentId?: string): Promise<string> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    const parentQuery = parentId ? `'${parentId}' in parents and ` : '';
    const q = `${parentQuery}name = '${name.replace(/'/g, "\\'")}' and mimeType = 'application/vnd.google-apps.folder' and trashed = false`;
    const list = await this.drive.files.list({ q, fields: 'files(id, name)', spaces: 'drive' });
    if (list.data.files && list.data.files.length > 0 && list.data.files[0].id) {
      return list.data.files[0].id;
    }
    const created = await this.drive.files.create({
      requestBody: {
        name,
        mimeType: 'application/vnd.google-apps.folder',
        parents: parentId ? [parentId] : undefined,
      },
      fields: 'id',
    });
    return created.data.id!;
  }

  async ensureHierarchy(): Promise<{ rootId: string; folders: Record<string, string> }> {
    const rootId = this.rootFolderId || (await this.ensureFolder('NEXORA ERP'));
    this.rootFolderId = rootId;
    const folders: Record<string, string> = {};
    for (const folderName of NEXORA_DRIVE_FOLDERS) {
      folders[folderName] = await this.ensureFolder(folderName, rootId);
    }
    return { rootId, folders };
  }

  async ensureAcademicAttendanceFolder(parts: {
    year: string;
    branch: string;
    semester: string;
    division: string;
  }): Promise<string> {
    const rootId = this.rootFolderId || (await this.ensureFolder('NEXORA ERP'));
    const academic = await this.ensureFolder('Academic Records', rootId);
    const yr = await this.ensureFolder(parts.year, academic);
    const br = await this.ensureFolder(parts.branch, yr);
    const sem = await this.ensureFolder(`Semester ${parts.semester}`, br);
    const div = await this.ensureFolder(`Division ${parts.division}`, sem);
    return this.ensureFolder('Attendance', div);
  }

  async uploadBuffer(params: {
    buffer: Buffer;
    fileName: string;
    mimeType: string;
    folderName: string;
  }): Promise<{ id: string; name: string; webViewLink?: string | null }> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    const rootId = this.rootFolderId || (await this.ensureFolder('NEXORA ERP'));
    const folderId = await this.ensureFolder(params.folderName, rootId);

    const res = await this.drive.files.create({
      requestBody: { name: params.fileName, parents: [folderId] },
      media: {
        mimeType: params.mimeType,
        body: Readable.from(params.buffer),
      },
      fields: 'id, name, webViewLink',
    });
    return {
      id: res.data.id!,
      name: res.data.name || params.fileName,
      webViewLink: res.data.webViewLink,
    };
  }

  async downloadStream(fileId: string): Promise<NodeJS.ReadableStream> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    const res = await this.drive.files.get(
      { fileId, alt: 'media' },
      { responseType: 'stream' },
    );
    return res.data as unknown as NodeJS.ReadableStream;
  }

  async exportXlsxStream(spreadsheetId: string): Promise<NodeJS.ReadableStream> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    const res = await this.drive.files.export(
      {
        fileId: spreadsheetId,
        mimeType: 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
      },
      { responseType: 'stream' },
    );
    return res.data as unknown as NodeJS.ReadableStream;
  }

  async renameFile(fileId: string, newName: string): Promise<void> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    await this.drive.files.update({ fileId, requestBody: { name: newName } });
  }

  async deleteFile(fileId: string): Promise<void> {
    if (!this.drive) throw new Error('Google Drive is not configured.');
    await this.drive.files.delete({ fileId });
  }
}
