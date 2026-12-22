import { Body, Controller, Get, Post, Query, Res, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { Response } from 'express';
import { IsArray, IsInt, IsNotEmpty, IsString, Max, Min } from 'class-validator';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';
import { AttendanceService } from './attendance.service';

class SubmitAttendanceDto {
  @IsString() @IsNotEmpty() classId: string;
  @IsString() @IsNotEmpty() subject: string;
  @IsString() @IsNotEmpty() date: string;
  @IsInt() @Min(1) @Max(10) lecturePeriod: number;
  @IsArray() entries: Array<{ denId: string; status: 'Present' | 'Absent' }>;
}

@ApiTags('Attendance')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('attendance')
export class AttendanceController {
  constructor(private readonly attendanceService: AttendanceService) {}

  @Post('submit')
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Submit attendance directly to monthly Google Spreadsheet' })
  submit(@CurrentUser() user: AuthenticatedUser, @Body() dto: SubmitAttendanceDto) {
    return this.attendanceService.submitAttendance(user, dto);
  }

  @Get('summary')
  @ApiOperation({ summary: 'Get monthly & subject-wise attendance summary from Google Sheets' })
  summary(
    @CurrentUser() user: AuthenticatedUser,
    @Query('classId') classId: string,
    @Query('month') month: string,
  ) {
    return this.attendanceService.getStudentAttendanceSummary(user, classId, month);
  }

  @Get('export')
  @Roles('Teacher', 'Admin')
  @ApiOperation({ summary: 'Download monthly attendance spreadsheet as Excel (.xlsx)' })
  async exportXlsx(
    @Query('classId') classId: string,
    @Query('month') month: string,
    @Res() res: Response,
  ) {
    const stream = await this.attendanceService.exportExcel(classId, month);
    res.setHeader(
      'Content-Type',
      'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet',
    );
    res.setHeader('Content-Disposition', `attachment; filename="attendance-${month}.xlsx"`);
    stream.pipe(res);
  }
}
