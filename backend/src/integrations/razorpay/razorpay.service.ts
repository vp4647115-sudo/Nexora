import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as crypto from 'crypto';
import Razorpay from 'razorpay';

@Injectable()
export class RazorpayService {
  private readonly logger = new Logger(RazorpayService.name);
  private client: Razorpay | null = null;
  private readonly keyId: string;
  private readonly keySecret: string;
  private readonly webhookSecret: string;

  constructor(private readonly config: ConfigService) {
    this.keyId = this.config.get<string>('razorpay.keyId') || '';
    this.keySecret = this.config.get<string>('razorpay.keySecret') || '';
    this.webhookSecret = this.config.get<string>('razorpay.webhookSecret') || '';

    if (
      this.keyId &&
      this.keySecret &&
      !this.keyId.includes('replace') &&
      !this.keySecret.includes('replace')
    ) {
      this.client = new Razorpay({ key_id: this.keyId, key_secret: this.keySecret });
    } else {
      this.logger.warn('Razorpay credentials not configured.');
    }
  }

  get isConfigured(): boolean {
    return this.client !== null;
  }

  get publicKeyId(): string {
    return this.keyId;
  }

  async createOrder(params: {
    amountPaise: number;
    receipt: string;
    notes?: Record<string, string>;
  }): Promise<{ id: string; amount: number; currency: string }> {
    if (!this.client) {
      throw new Error('Razorpay payment gateway is not configured on the server.');
    }
    const order = await this.client.orders.create({
      amount: params.amountPaise,
      currency: 'INR',
      receipt: params.receipt,
      notes: params.notes,
    });
    return {
      id: order.id,
      amount: Number(order.amount),
      currency: order.currency,
    };
  }

  verifyPaymentSignature(params: {
    orderId: string;
    paymentId: string;
    signature: string;
  }): boolean {
    if (!this.keySecret) return false;
    const body = `${params.orderId}|${params.paymentId}`;
    const expected = crypto
      .createHmac('sha256', this.keySecret)
      .update(body)
      .digest('hex');
    const a = Buffer.from(expected, 'utf8');
    const b = Buffer.from(params.signature, 'utf8');
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  }

  verifyWebhookSignature(rawBody: string, signature: string): boolean {
    if (!this.webhookSecret) return false;
    const expected = crypto
      .createHmac('sha256', this.webhookSecret)
      .update(rawBody)
      .digest('hex');
    const a = Buffer.from(expected, 'utf8');
    const b = Buffer.from(signature, 'utf8');
    return a.length === b.length && crypto.timingSafeEqual(a, b);
  }

  async createRefund(paymentId: string, amountPaise: number, reason: string) {
    if (!this.client) {
      throw new Error('Razorpay payment gateway is not configured.');
    }
    return this.client.payments.refund(paymentId, {
      amount: amountPaise,
      notes: { reason },
    });
  }
}
