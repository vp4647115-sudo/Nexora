import { Module } from '@nestjs/common';
import { ConfigModule } from '@nestjs/config';
import { ScheduleModule } from '@nestjs/schedule';
import { ThrottlerGuard, ThrottlerModule } from '@nestjs/throttler';
import { APP_GUARD } from '@nestjs/core';
import envConfig from './config/env.config';
import { IntegrationsModule } from './integrations/integrations.module';
import { AuthController } from './auth/auth.controller';
import { AuthService } from './auth/auth.service';
import { RegistrationController } from './auth/registration.controller';
import { RegistrationService } from './auth/registration.service';
import { AdminController } from './admin/admin.controller';
import { AdminService } from './admin/admin.service';
import { AttendanceController } from './attendance/attendance.controller';
import { AttendanceService } from './attendance/attendance.service';
import { MarksController } from './marks/marks.controller';
import { PaymentsController } from './payments/payments.controller';
import { ResourcesController } from './resources/resources.controller';
import { NotificationsController } from './notifications/notifications.controller';
import {
  AssignmentsController,
  ExaminationsController,
  IntegrationsController,
  ReportsController,
  StudentsController,
  SynchronizationController,
  TeachersController,
  TimetableController,
} from './erp/erp.controllers';
import { AutomationService } from './automation/automation.service';
import { ExtensionsController } from './extensions/extensions.controller';
import { HealthController } from './common/health.controller';

@Module({
  imports: [
    ConfigModule.forRoot({ isGlobal: true, load: [envConfig] }),
    ScheduleModule.forRoot(),
    ThrottlerModule.forRoot([{ ttl: 60000, limit: 120 }]),
    IntegrationsModule,
  ],
  controllers: [
    HealthController,
    AuthController,
    RegistrationController,
    AdminController,
    StudentsController,
    TeachersController,
    AttendanceController,
    MarksController,
    AssignmentsController,
    TimetableController,
    ExaminationsController,
    ResourcesController,
    NotificationsController,
    PaymentsController,
    ReportsController,
    SynchronizationController,
    IntegrationsController,
    ExtensionsController,
  ],
  providers: [
    AuthService,
    RegistrationService,
    AdminService,
    AttendanceService,
    AutomationService,
    { provide: APP_GUARD, useClass: ThrottlerGuard },
  ],
})
export class AppModule {}
