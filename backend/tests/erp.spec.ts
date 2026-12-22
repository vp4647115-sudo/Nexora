import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import { RazorpayService } from '../src/integrations/razorpay/razorpay.service';
import { ExtensionsController } from '../src/extensions/extensions.controller';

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
});
