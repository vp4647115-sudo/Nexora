import { ConflictException } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { RegistrationService } from '../src/auth/registration.service';
import { ExtensionsController } from '../src/extensions/extensions.controller';
import { RazorpayService } from '../src/integrations/razorpay/razorpay.service';

describe('NEXORA Backend Core Services', () => {
  it('RazorpayService verifies valid HMAC-SHA256 payment and webhook signatures', () => {
    const config = new ConfigService({
      razorpay: {
        keyId: 'rzp_test_123',
        keySecret: 'test_secret_abc',
        webhookSecret: 'wh_secret_xyz',
      },
    });
    const service = new RazorpayService(config);

    const orderId = 'order_Nx001';
    const paymentId = 'pay_Nx001';
    const sig = crypto
      .createHmac('sha256', 'test_secret_abc')
      .update(`${orderId}|${paymentId}`)
      .digest('hex');

    expect(service.verifyPaymentSignature({ orderId, paymentId, signature: sig })).toBe(true);
    expect(service.verifyPaymentSignature({ orderId, paymentId, signature: 'tampered' })).toBe(false);

    const rawBody = JSON.stringify({ event: 'payment.captured' });
    const whSig = crypto.createHmac('sha256', 'wh_secret_xyz').update(rawBody).digest('hex');
    expect(service.verifyWebhookSignature(rawBody, whSig)).toBe(true);
  });

  it('ExtensionsController attendance projection is advisory-only and accurate', () => {
    const ctrl = new ExtensionsController({} as any);
    const res = ctrl.projectAttendance({ attended: 15, total: 25, targetPct: 75 });
    expect(res.advisoryOnly).toBe(true);
    expect(res.currentPercentage).toBe(60);
    expect(res.consecutiveClassesNeeded).toBe(15);
  });

  it('RegistrationService verifies email OTP without phone OTP and rejects duplicate mobile/email/name/enrol', async () => {
    const config = new ConfigService({ smtp: { otpSecret: 'test-secret' } });
    const emailService = { sendEmailOtp: jest.fn().mockResolvedValue(true) } as any;
    const supabase = {
      db: {
        from: jest.fn((table: string) => {
          const chain: any = {
            select: jest.fn(() => chain),
            or: jest.fn(() => chain),
            ilike: jest.fn(() => chain),
            eq: jest.fn(() => chain),
            maybeSingle: jest.fn(() =>
              Promise.resolve({
                data: table === 'users' ? { id: 'existing_user' } : null,
                error: null,
              }),
            ),
          };
          return chain;
        }),
      },
    } as any;

    const reg = new RegistrationService(
      config,
      { sendPushNotification: jest.fn() } as any,
      supabase,
      { log: jest.fn() } as any,
      emailService,
    );

    const sent = await reg.sendEmailOtp('aarav@college.edu');
    expect(sent.sent).toBe(true);
    expect(emailService.sendEmailOtp).toHaveBeenCalledTimes(1);

    // Inject verified proof directly for unit test of duplicate rejection
    (reg as any).otpStore.set('aarav@college.edu', {
      email: 'aarav@college.edu',
      codeHash: 'x',
      expiresAt: Date.now() + 60000,
      attempts: 0,
      verifiedProof: 'proof-123',
    });

    await expect(
      reg.submitRegistration({
        role: 'Student',
        username: 'aarav',
        fullName: 'Aarav Sharma',
        email: 'aarav@college.edu',
        mobileNumber: '9876543210',
        emailProof: 'proof-123',
        enrollmentNumber: '2401001',
        programmeId: 'p1',
        branchId: 'b1',
        academicYearId: 'y1',
      }),
    ).rejects.toThrow(ConflictException);
  });
});
