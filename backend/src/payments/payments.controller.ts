import {
  BadRequestException,
  Body,
  Controller,
  ForbiddenException,
  Get,
  Headers,
  Post,
  Req,
  UseGuards,
} from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsIn, IsNotEmpty, IsString } from 'class-validator';
import PDFDocument from 'pdfkit';
import { v4 as uuidv4 } from 'uuid';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { FirebaseService } from '../integrations/firebase/firebase.service';
import { GoogleDriveService } from '../integrations/google-drive/google-drive.service';
import { RazorpayService } from '../integrations/razorpay/razorpay.service';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';
import { AuditService } from '../security/audit.service';

class CreateOrderDto {
  @IsIn(['TUITION_INSTALLMENT', 'EXAMINATION_FEE'])
  feeType: 'TUITION_INSTALLMENT' | 'EXAMINATION_FEE';

  @IsString() @IsNotEmpty() referenceId: string;
  @IsString() @IsNotEmpty() idempotencyKey: string;
}

class VerifyPaymentDto {
  @IsString() @IsNotEmpty() razorpayOrderId: string;
  @IsString() @IsNotEmpty() razorpayPaymentId: string;
  @IsString() @IsNotEmpty() razorpaySignature: string;
}

@ApiTags('Payments')
@Controller('payments')
export class PaymentsController {
  constructor(
    private readonly razorpay: RazorpayService,
    private readonly supabase: SupabaseService,
    private readonly drive: GoogleDriveService,
    private readonly firebase: FirebaseService,
    private readonly audit: AuditService,
  ) {}

  @Post('orders')
  @UseGuards(FirebaseAuthGuard, RolesGuard)
  @Roles('Student')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Validate outstanding fee server-side and create Razorpay order' })
  async createOrder(@CurrentUser() user: AuthenticatedUser, @Body() dto: CreateOrderDto) {
    if (!user.profileId) throw new ForbiddenException('Student profile required.');

    // Idempotency check
    const { data: existingOrder } = await this.supabase.db
      .from('payment_orders')
      .select('*')
      .eq('idempotency_key', dto.idempotencyKey)
      .maybeSingle();
    if (existingOrder) {
      return {
        orderId: existingOrder.razorpay_order_id,
        amountPaise: existingOrder.amount_paise,
        currency: existingOrder.currency,
        keyId: this.razorpay.publicKeyId,
      };
    }

    let amountPaise = 0;
    if (dto.feeType === 'TUITION_INSTALLMENT') {
      const { data: inst } = await this.supabase.db
        .from('fee_installments')
        .select('id, amount_paise, status, student_fee_plans!inner(student_id)')
        .eq('id', dto.referenceId)
        .single();
      if (!inst || (inst as any).student_fee_plans.student_id !== user.profileId) {
        throw new ForbiddenException('Installment not found for this student.');
      }
      if (inst.status === 'PAID') throw new BadRequestException('Installment already paid.');
      amountPaise = Number(inst.amount_paise);
    } else {
      const { data: examFee } = await this.supabase.db
        .from('examination_fees')
        .select('id, amount_paise, is_open')
        .eq('id', dto.referenceId)
        .single();
      if (!examFee || !examFee.is_open) {
        throw new BadRequestException('Examination fee window is closed.');
      }
      amountPaise = Number(examFee.amount_paise);
    }

    const rzpOrder = await this.razorpay.createOrder({
      amountPaise,
      receipt: `nx_${uuidv4().slice(0, 12)}`,
      notes: { studentId: user.profileId, feeType: dto.feeType, referenceId: dto.referenceId },
    });

    await this.supabase.db.from('payment_orders').insert({
      student_id: user.profileId,
      razorpay_order_id: rzpOrder.id,
      fee_type: dto.feeType,
      reference_id: dto.referenceId,
      amount_paise: amountPaise,
      status: 'CREATED',
      idempotency_key: dto.idempotencyKey,
    });

    return {
      orderId: rzpOrder.id,
      amountPaise,
      currency: rzpOrder.currency,
      keyId: this.razorpay.publicKeyId,
    };
  }

  @Post('verify')
  @UseGuards(FirebaseAuthGuard, RolesGuard)
  @Roles('Student')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Verify Razorpay signature, update ledger, generate PDF receipt & upload to Drive' })
  async verifyPayment(@CurrentUser() user: AuthenticatedUser, @Body() dto: VerifyPaymentDto) {
    const valid = this.razorpay.verifyPaymentSignature({
      orderId: dto.razorpayOrderId,
      paymentId: dto.razorpayPaymentId,
      signature: dto.razorpaySignature,
    });
    if (!valid) throw new BadRequestException('Invalid Razorpay payment signature.');

    const { data: order } = await this.supabase.db
      .from('payment_orders')
      .select('*')
      .eq('razorpay_order_id', dto.razorpayOrderId)
      .eq('student_id', user.profileId)
      .single();
    if (!order) throw new BadRequestException('Order not found.');
    if (order.status === 'PAID') return { verified: true, alreadyProcessed: true };

    const { data: tx } = await this.supabase.db
      .from('payment_transactions')
      .insert({
        payment_order_id: order.id,
        razorpay_payment_id: dto.razorpayPaymentId,
        razorpay_signature: dto.razorpaySignature,
        amount_paise: order.amount_paise,
        status: 'CAPTURED',
      })
      .select('id')
      .single();

    await this.supabase.db
      .from('payment_orders')
      .update({ status: 'PAID' })
      .eq('id', order.id);

    if (order.fee_type === 'TUITION_INSTALLMENT') {
      await this.supabase.db
        .from('fee_installments')
        .update({ status: 'PAID', paid_at: new Date().toISOString() })
        .eq('id', order.reference_id);
    }

    await this.supabase.db.from('financial_ledger').insert({
      student_id: user.profileId,
      entry_type: 'CREDIT',
      amount_paise: order.amount_paise,
      reference_type: order.fee_type,
      reference_id: order.reference_id,
      description: `Razorpay payment ${dto.razorpayPaymentId}`,
    });

    const receiptNumber = `NX-${Date.now()}`;
    let driveFileId: string | null = null;
    if (this.drive.isConfigured) {
      const pdfBuffer = await this.buildReceiptPdf({
        receiptNumber,
        denId: user.denId || '',
        paymentId: dto.razorpayPaymentId,
        amountInr: Number(order.amount_paise) / 100,
      });
      const uploaded = await this.drive.uploadBuffer({
        buffer: pdfBuffer,
        fileName: `${receiptNumber}.pdf`,
        mimeType: 'application/pdf',
        folderName: 'Payment receipts',
      });
      driveFileId = uploaded.id;
    }

    if (tx?.id) {
      await this.supabase.db.from('payment_receipts').insert({
        payment_transaction_id: tx.id,
        receipt_number: receiptNumber,
        drive_file_id: driveFileId,
      });
    }

    await this.audit.log({
      actorUserId: user.id,
      actorRole: user.role,
      action: 'PAYMENT_CAPTURED',
      resourceType: 'payment_order',
      resourceId: order.id,
    });

    return { verified: true, receiptNumber, driveFileId };
  }

  @Post('webhook')
  @ApiOperation({ summary: 'Authenticated Razorpay webhook endpoint' })
  async webhook(
    @Headers('x-razorpay-signature') signature: string,
    @Req() req: any,
  ) {
    const rawBody = req.rawBody
      ? req.rawBody.toString('utf8')
      : JSON.stringify(req.body || {});
    if (!signature || !this.razorpay.verifyWebhookSignature(rawBody, signature)) {
      throw new ForbiddenException('Invalid webhook signature.');
    }
    const event = req.body?.event as string | undefined;
    const entity = req.body?.payload?.payment?.entity;
    if (event === 'payment.captured' && entity?.order_id && entity?.id) {
      await this.supabase.db
        .from('payment_orders')
        .update({ status: 'PAID' })
        .eq('razorpay_order_id', entity.order_id);
    } else if (event === 'payment.failed' && entity?.order_id) {
      await this.supabase.db
        .from('payment_orders')
        .update({ status: 'FAILED' })
        .eq('razorpay_order_id', entity.order_id);
    }
    return { received: true, event: event ?? 'unknown' };
  }

  @Get('history')
  @UseGuards(FirebaseAuthGuard, RolesGuard)
  @Roles('Student', 'Admin')
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Fetch payment history and receipts' })
  async history(@CurrentUser() user: AuthenticatedUser) {
    const query = this.supabase.db
      .from('payment_orders')
      .select('*, payment_transactions(*, payment_receipts(*))')
      .order('created_at', { ascending: false });

    const { data } = user.role === 'Student'
      ? await query.eq('student_id', user.profileId)
      : await query.limit(100);
    return data || [];
  }

  private buildReceiptPdf(info: {
    receiptNumber: string;
    denId: string;
    paymentId: string;
    amountInr: number;
  }): Promise<Buffer> {
    return new Promise((resolve) => {
      const doc = new PDFDocument({ size: 'A4', margin: 50 });
      const chunks: Buffer[] = [];
      doc.on('data', (c: Buffer) => chunks.push(c));
      doc.on('end', () => resolve(Buffer.concat(chunks)));
      doc.fontSize(20).text('NEXORA COLLEGE ERP — FEE RECEIPT');
      doc.moveDown();
      doc.fontSize(12).text(`Receipt Number: ${info.receiptNumber}`);
      doc.text(`Student DEN ID: ${info.denId}`);
      doc.text(`Razorpay Payment ID: ${info.paymentId}`);
      doc.text(`Amount Paid: INR ${info.amountInr.toFixed(2)}`);
      doc.text(`Issued At: ${new Date().toISOString()}`);
      doc.end();
    });
  }
}
