import { Body, Controller, Get, Param, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsBoolean, IsOptional, IsString } from 'class-validator';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';
import { AdminService } from './admin.service';

class ReviewRegistrationDto {
  @IsBoolean() approve: boolean;
  @IsOptional() @IsString() rejectionReason?: string;
}

@ApiTags('Admin')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Roles('Admin')
@Controller('admin')
export class AdminController {
  constructor(private readonly adminService: AdminService) {}

  @Get('registrations')
  @ApiOperation({ summary: 'List registration requests by status' })
  listRegistrations(@Query('status') status = 'PENDING') {
    return this.adminService.listRegistrations(status);
  }

  @Post('registrations/:id/review')
  @ApiOperation({ summary: 'Approve or reject a pending registration request' })
  reviewRegistration(
    @CurrentUser() admin: AuthenticatedUser,
    @Param('id') id: string,
    @Body() dto: ReviewRegistrationDto,
  ) {
    return this.adminService.reviewRegistration(admin, id, dto.approve, dto.rejectionReason);
  }

  @Post('users/:id/suspend')
  @ApiOperation({ summary: 'Suspend user account and revoke Firebase tokens' })
  suspend(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.adminService.suspendUser(admin, id, true);
  }

  @Post('users/:id/restore')
  @ApiOperation({ summary: 'Restore suspended user account' })
  restore(@CurrentUser() admin: AuthenticatedUser, @Param('id') id: string) {
    return this.adminService.suspendUser(admin, id, false);
  }

  @Get('integrations/health')
  @ApiOperation({ summary: 'Inspect server-side integration connection status' })
  health() {
    return this.adminService.getIntegrationHealth();
  }

  @Get('audit-logs')
  @ApiOperation({ summary: 'Fetch recent security and administrative audit logs' })
  auditLogs(@Query('limit') limit = '50') {
    return this.adminService.getAuditLogs(Math.min(200, Number(limit) || 50));
  }
}
