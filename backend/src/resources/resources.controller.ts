import {
  BadRequestException,
  Body,
  Controller,
  Delete,
  ForbiddenException,
  Get,
  Param,
  Patch,
  Post,
  Query,
  Res,
  UploadedFile,
  UseGuards,
  UseInterceptors,
} from '@nestjs/common';
import { FileInterceptor } from '@nestjs/platform-express';
import { ApiBearerAuth, ApiConsumes, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Response } from 'express';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/auth.decorators';
import { GoogleDriveService } from '../integrations/google-drive/google-drive.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard } from '../security/auth.guards';
import { AuditService } from '../security/audit.service';

@ApiTags('Resources')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard)
@Controller('resources')
export class ResourcesController {
  constructor(
    private readonly drive: GoogleDriveService,
    private readonly supabase: SupabaseService,
    private readonly audit: AuditService,
  ) {}

  @Post('upload')
  @UseInterceptors(FileInterceptor('file', { limits: { fileSize: 25 * 1024 * 1024 } }))
  @ApiConsumes('multipart/form-data')
  @ApiOperation({ summary: 'Upload authorized file (max 25 MB) to private Google Drive and register metadata' })
  async upload(
    @CurrentUser() user: AuthenticatedUser,
    @UploadedFile()
    file: { originalname: string; mimetype: string; size: number; buffer: Buffer },
    @Body() body: { folderCategory?: string; audience?: string; classId?: string },
  ) {
    if (!file) throw new BadRequestException('File is required.');
    const audience = body.audience || 'private';
    if (audience !== 'private' && user.role === 'Student') {
      throw new ForbiddenException('Students can only upload private files or submissions.');
    }

    const folderCategory = body.folderCategory || 'Study resources';
    const uploaded = await this.drive.uploadBuffer({
      buffer: file.buffer,
      fileName: file.originalname,
      mimeType: file.mimetype || 'application/octet-stream',
      folderName: folderCategory,
    });

    const { data: reg } = await this.supabase.db
      .from('drive_file_registry')
      .insert({
        drive_file_id: uploaded.id,
        owner_user_id: user.id,
        folder_category: folderCategory,
        file_name: uploaded.name,
        mime_type: file.mimetype || 'application/octet-stream',
        size_bytes: file.size,
        audience,
        class_id: body.classId || null,
      })
      .select('*')
      .single();

    await this.audit.log({
      actorUserId: user.id,
      actorRole: user.role,
      action: 'DRIVE_FILE_UPLOADED',
      resourceType: 'drive_file',
      resourceId: uploaded.id,
    });

    return reg;
  }

  @Get(':id/download')
  @ApiOperation({ summary: 'Stream authorized file from Google Drive' })
  async download(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Res() res: Response,
  ) {
    const { data: reg } = await this.supabase.db
      .from('drive_file_registry')
      .select('*')
      .eq('id', id)
      .single();
    if (!reg) throw new BadRequestException('File not found.');
    if (reg.audience === 'private' && reg.owner_user_id !== user.id && user.role !== 'Admin') {
      throw new ForbiddenException('Access denied.');
    }

    const stream = await this.drive.downloadStream(reg.drive_file_id);
    res.setHeader('Content-Type', reg.mime_type);
    res.setHeader('Content-Disposition', `inline; filename="${encodeURIComponent(reg.file_name)}"`);
    stream.pipe(res);
  }

  @Patch(':id/rename')
  @ApiOperation({ summary: 'Rename Drive file' })
  async rename(
    @CurrentUser() user: AuthenticatedUser,
    @Param('id') id: string,
    @Body('name') name: string,
  ) {
    const { data: reg } = await this.supabase.db
      .from('drive_file_registry')
      .select('*')
      .eq('id', id)
      .single();
    if (!reg || (reg.owner_user_id !== user.id && user.role !== 'Admin')) {
      throw new ForbiddenException('Not authorized.');
    }
    await this.drive.renameFile(reg.drive_file_id, name);
    await this.supabase.db.from('drive_file_registry').update({ file_name: name }).eq('id', id);
    return { renamed: true };
  }

  @Delete(':id')
  @ApiOperation({ summary: 'Delete authorized file from Google Drive and registry' })
  async remove(@CurrentUser() user: AuthenticatedUser, @Param('id') id: string) {
    const { data: reg } = await this.supabase.db
      .from('drive_file_registry')
      .select('*')
      .eq('id', id)
      .single();
    if (!reg || (reg.owner_user_id !== user.id && user.role !== 'Admin')) {
      throw new ForbiddenException('Not authorized.');
    }
    await this.drive.deleteFile(reg.drive_file_id);
    await this.supabase.db.from('drive_file_registry').delete().eq('id', id);
    return { deleted: true };
  }

  @Get('search')
  @ApiOperation({ summary: 'Search authorized resources in Supabase registry' })
  async search(@Query('q') q = '') {
    const { data } = await this.supabase.db
      .from('drive_file_registry')
      .select('*')
      .ilike('file_name', `%${q.trim()}%`)
      .limit(50);
    return data || [];
  }
}
