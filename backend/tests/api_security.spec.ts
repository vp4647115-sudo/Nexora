import { ExecutionContext, ForbiddenException, INestApplication, UnauthorizedException, ValidationPipe } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Test } from '@nestjs/testing';
import * as crypto from 'crypto';
import request from 'supertest';
import { AdminController } from '../src/admin/admin.controller';
import { AdminService } from '../src/admin/admin.service';
import { AuthenticatedUser } from '../src/common/decorators/auth.decorators';
import { AssignmentsController, ExaminationsController } from '../src/erp/erp.controllers';
import { FirebaseService } from '../src/integrations/firebase/firebase.service';
import { GoogleDriveService } from '../src/integrations/google-drive/google-drive.service';
import { RazorpayService } from '../src/integrations/razorpay/razorpay.service';
import { GoogleSheetsService } from '../src/integrations/google-sheets/google-sheets.service';
import { SupabaseService } from '../src/integrations/supabase/supabase.service';
import { MarksController } from '../src/marks/marks.controller';
import { NotificationsController } from '../src/notifications/notifications.controller';
import { PaymentsController } from '../src/payments/payments.controller';
import { AuditService } from '../src/security/audit.service';
import { FirebaseAuthGuard, RolesGuard } from '../src/security/auth.guards';
import { Reflector } from '@nestjs/core';

describe('NEXORA ERP API, Security & RBAC Integration Tests', () => {
  let app: INestApplication;
  let activeMockUser: AuthenticatedUser | null = null;

  const mockSupabase = {
    isConfigured: true,
    db: {
      from: jest.fn((table: string) => {
        const chain: any = {
          select: jest.fn(() => chain),
          eq: jest.fn(() => chain),
          in: jest.fn(() => chain),
          insert: jest.fn(() => chain),
          update: jest.fn(() => chain),
          order: jest.fn(() => chain),
          limit: jest.fn(() => Promise.resolve({ data: [], error: null })),
          maybeSingle: jest.fn(() =>
            Promise.resolve({
              data: table === 'spreadsheet_registry' ? { spreadsheet_id: 'sheet_123' } : null,
              error: null,
            }),
          ),
          single: jest.fn(() =>
            Promise.resolve({
              data:
                table === 'teacher_profiles'
                  ? { can_notify_all_students: false }
                  : { id: 'row_1' },
              error: null,
            }),
          ),
        };
        return chain;
      }),
    },
  };

  const mockSheets = {
    isConfigured: true,
    writeMarksRows: jest.fn().mockResolvedValue(undefined),
    readMarksRows: jest.fn().mockResolvedValue([
      ['DEN2401001', 'OS', 'Unit 1', '2', '2', '4', '2', '4', '2', '4', '2', '4', '4', '30', 'PUBLISHED'],
      ['DEN2401001', 'OS', 'Unit 2', '1', '1', '2', '1', '2', '1', '2', '1', '2', '2', '15', 'DRAFT'],
      ['DEN2401002', 'OS', 'Unit 1', '2', '2', '4', '2', '4', '2', '4', '2', '4', '4', '30', 'PUBLISHED'],
    ]),
  };

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      controllers: [
        AdminController,
        AssignmentsController,
        ExaminationsController,
        MarksController,
        NotificationsController,
        PaymentsController,
      ],
      providers: [
        Reflector,
        RolesGuard,
        {
          provide: ConfigService,
          useValue: new ConfigService({
            razorpay: {
              keyId: 'rzp_test_123',
              keySecret: 'secret_123',
              webhookSecret: 'wh_secret_123',
            },
          }),
        },
        RazorpayService,
        { provide: SupabaseService, useValue: mockSupabase },
        { provide: GoogleSheetsService, useValue: mockSheets },
        { provide: GoogleDriveService, useValue: { isConfigured: false } },
        { provide: FirebaseService, useValue: { isConfigured: false, sendPushNotification: jest.fn() } },
        { provide: AuditService, useValue: { log: jest.fn() } },
        {
          provide: AdminService,
          useValue: {
            listRegistrations: jest.fn().mockResolvedValue([]),
            getIntegrationHealth: jest.fn().mockResolvedValue({ supabase: 'CONNECTED' }),
          },
        },
      ],
    })
      .overrideGuard(FirebaseAuthGuard)
      .useValue({
        canActivate: (ctx: ExecutionContext) => {
          const req = ctx.switchToHttp().getRequest();
          if (!activeMockUser) throw new UnauthorizedException('Missing token');
          if (activeMockUser.status !== 'APPROVED') throw new ForbiddenException('Not approved');
          req.user = activeMockUser;
          return true;
        },
      })
      .compile();

    app = moduleRef.createNestApplication({ rawBody: true });
    app.setGlobalPrefix('api/v1');
    app.useGlobalPipes(
      new ValidationPipe({ whitelist: true, forbidNonWhitelisted: true, transform: true }),
    );
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('rejects unauthenticated requests with 401', async () => {
    activeMockUser = null;
    await request(app.getHttpServer()).get('/api/v1/admin/registrations').expect(401);
  });

  it('prevents Student from accessing Admin or Teacher endpoints (403)', async () => {
    activeMockUser = {
      id: 'u1',
      firebaseUid: 'fb1',
      username: 'aarav',
      email: 'aarav@college.edu',
      role: 'Student',
      status: 'APPROVED',
      mfaEnabled: false,
      denId: 'DEN2401001',
    };
    await request(app.getHttpServer()).get('/api/v1/admin/registrations').expect(403);
    await request(app.getHttpServer())
      .post('/api/v1/marks/publish')
      .send({
        classId: 'c1',
        subject: 'OS',
        examType: 'Class test',
        unit: 1,
        denId: 'DEN2401001',
        questionMarks: [2, 2, 4, 2, 4, 2, 4, 2, 4, 4],
        publish: true,
      })
      .expect(403);
  });

  it('filters marks results so Students only see their own PUBLISHED results', async () => {
    activeMockUser = {
      id: 'u1',
      firebaseUid: 'fb1',
      username: 'aarav',
      email: 'aarav@college.edu',
      role: 'Student',
      status: 'APPROVED',
      mfaEnabled: false,
      denId: 'DEN2401001',
    };
    const res = await request(app.getHttpServer())
      .get('/api/v1/marks/results?classId=c1')
      .expect(200);
    expect(res.body.rows).toHaveLength(1);
    expect(res.body.rows[0][0]).toBe('DEN2401001');
    expect(res.body.rows[0][14]).toBe('PUBLISHED');
  });

  it('rejects out-of-range question marks (400) and non-whitelisted DTO properties (400)', async () => {
    activeMockUser = {
      id: 't1',
      firebaseUid: 'fb_t1',
      username: 'ananya',
      email: 'ananya@college.edu',
      role: 'Teacher',
      status: 'APPROVED',
      mfaEnabled: false,
      profileId: 'tp1',
      sipId: 'SIP1042',
    };
    await request(app.getHttpServer())
      .post('/api/v1/marks/publish')
      .send({
        classId: 'c1',
        subject: 'OS',
        examType: 'Class test',
        unit: 1,
        denId: 'DEN2401001',
        questionMarks: [99, 2, 4, 2, 4, 2, 4, 2, 4, 4],
        publish: true,
      })
      .expect(400);

    await request(app.getHttpServer())
      .post('/api/v1/assignments')
      .send({
        class_id: 'c1',
        subject_id: 's1',
        title: 'Test',
        unit_number: 1,
        instructions: 'Do it',
        due_date: '2026-12-30',
        teacher_id: 'injected_other_teacher',
      })
      .expect(400);
  });

  it('blocks Teacher without institution permission from sending INSTITUTION notifications (403)', async () => {
    activeMockUser = {
      id: 't1',
      firebaseUid: 'fb_t1',
      username: 'ananya',
      email: 'ananya@college.edu',
      role: 'Teacher',
      status: 'APPROVED',
      mfaEnabled: false,
      profileId: 'tp1',
    };
    await request(app.getHttpServer())
      .post('/api/v1/notifications/send')
      .send({
        title: 'Holiday',
        body: 'Test',
        category: 'ANNOUNCEMENT',
        audienceType: 'INSTITUTION',
      })
      .expect(403);
  });

  it('verifies Razorpay webhook signature and rejects forged webhooks (403)', async () => {
    const payload = {
      event: 'payment.captured',
      payload: { payment: { entity: { id: 'pay_1', order_id: 'order_1' } } },
    };
    const raw = JSON.stringify(payload);
    const validSig = crypto.createHmac('sha256', 'wh_secret_123').update(raw).digest('hex');

    await request(app.getHttpServer())
      .post('/api/v1/payments/webhook')
      .set('x-razorpay-signature', 'forged_sig')
      .send(payload)
      .expect(403);

    const ok = await request(app.getHttpServer())
      .post('/api/v1/payments/webhook')
      .set('x-razorpay-signature', validSig)
      .send(payload)
      .expect(201);
    expect(ok.body.received).toBe(true);
  });
});
