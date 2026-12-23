import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as nodemailer from 'nodemailer';

@Injectable()
export class EmailService {
  private readonly logger = new Logger(EmailService.name);

  constructor(private readonly config: ConfigService) {}

  private createTransporter() {
    const host = this.config.get<string>('smtp.host');
    const port = this.config.get<number>('smtp.port') || 587;
    const user = this.config.get<string>('smtp.user');
    const pass = this.config.get<string>('smtp.password');
    if (!host || !user || !pass || pass.includes('replace-with')) {
      return null;
    }
    return {
      user,
      fromName: this.config.get<string>('smtp.fromName') || 'NEXORA College ERP',
      transporter: nodemailer.createTransport({
        host,
        port,
        secure: port === 465,
        requireTLS: port === 587,
        auth: { user, pass },
      }),
    };
  }

  private wrapHtml(title: string, bodyHtml: string): string {
    return `<!DOCTYPE html>
<html lang="en">
<head><meta charset="utf-8"><meta name="viewport" content="width=device-width,initial-scale=1"></head>
<body style="margin:0;padding:24px;background:#F6F8FC;font-family:Arial,Helvetica,sans-serif;color:#101829;">
  <table role="presentation" width="100%" cellspacing="0" cellpadding="0" style="max-width:560px;margin:0 auto;background:#FFFFFF;border:1px solid #E2E8F0;border-radius:12px;overflow:hidden;">
    <tr>
      <td style="padding:20px 24px;background:#1D4ED8;color:#FFFFFF;">
        <strong style="font-size:18px;letter-spacing:0.6px;">NEXORA</strong>
        <div style="font-size:12px;opacity:0.9;margin-top:2px;">College ERP Academic Portal</div>
      </td>
    </tr>
    <tr>
      <td style="padding:24px;">
        <h2 style="margin:0 0 12px;font-size:18px;color:#11213C;">${title}</h2>
        ${bodyHtml}
      </td>
    </tr>
    <tr>
      <td style="padding:14px 24px;background:#F8FAFC;border-top:1px solid #E2E8F0;font-size:12px;color:#58677E;">
        This is an automated academic notification from NEXORA College ERP. Please do not share your password with anyone.
      </td>
    </tr>
  </table>
</body>
</html>`;
  }

  async sendEmailOtp(toEmail: string, code: string): Promise<boolean> {
    const mail = this.createTransporter();
    if (!mail) {
      this.logger.warn(`SMTP not configured; OTP not sent to ${toEmail}`);
      return false;
    }

    const html = this.wrapHtml(
      'Verify your college email address',
      `<p style="margin:0 0 14px;line-height:1.5;color:#39455B;">Use the 6-digit verification code below to continue your NEXORA College ERP registration. This code is valid for 5 minutes.</p>
       <div style="padding:14px 18px;background:#EAF1FF;border:1px solid #DCE8FC;border-radius:10px;text-align:center;font-size:26px;font-weight:700;letter-spacing:6px;color:#1D4ED8;">${code}</div>`,
    );

    await mail.transporter.sendMail({
      from: `"${mail.fromName}" <${mail.user}>`,
      replyTo: mail.user,
      to: toEmail,
      subject: 'NEXORA ERP Verification Code',
      text: `Your NEXORA College ERP verification code is ${code}. It is valid for 5 minutes.`,
      html,
      headers: {
        'X-Entity-Ref-ID': `nexora-otp-${Date.now()}`,
        'Auto-Submitted': 'auto-generated',
      },
    });
    return true;
  }

  async sendApprovalCredentials(params: {
    toEmail: string;
    fullName: string;
    role: string;
    loginId: string;
    username: string;
    temporaryPassword: string;
  }): Promise<boolean> {
    const mail = this.createTransporter();
    if (!mail) {
      this.logger.warn(`SMTP not configured; approval credentials not emailed to ${params.toEmail}`);
      return false;
    }

    const html = this.wrapHtml(
      `Welcome to NEXORA ERP, ${params.fullName}`,
      `<p style="margin:0 0 14px;line-height:1.5;color:#39455B;">Your ${params.role} account has been approved by the Head of Department. You can now sign in to the NEXORA ERP Android application using the credentials below:</p>
       <table role="presentation" width="100%" cellspacing="0" cellpadding="8" style="background:#F6F8FC;border:1px solid #E2E8F0;border-radius:10px;margin-bottom:16px;font-size:14px;">
         <tr><td style="color:#58677E;width:42%;">Login ID</td><td style="font-weight:700;color:#101829;">${params.loginId}</td></tr>
         <tr><td style="color:#58677E;">Username</td><td style="font-weight:700;color:#101829;">${params.username}</td></tr>
         <tr><td style="color:#58677E;">Temporary Password</td><td style="font-weight:700;color:#1D4ED8;">${params.temporaryPassword}</td></tr>
       </table>
       <p style="margin:0;line-height:1.5;color:#58677E;font-size:13px;">For security, please change your temporary password immediately after your first sign-in.</p>`,
    );

    await mail.transporter.sendMail({
      from: `"${mail.fromName}" <${mail.user}>`,
      replyTo: mail.user,
      to: params.toEmail,
      subject: `Your NEXORA ERP ${params.role} Account Is Approved`,
      text: [
        `Hello ${params.fullName},`,
        '',
        `Your NEXORA ERP ${params.role} account has been approved.`,
        `Login ID: ${params.loginId}`,
        `Username: ${params.username}`,
        `Temporary Password: ${params.temporaryPassword}`,
        '',
        'Please change your password after signing in.',
      ].join('\n'),
      html,
      headers: {
        'X-Entity-Ref-ID': `nexora-approval-${Date.now()}`,
        'Auto-Submitted': 'auto-generated',
      },
    });
    return true;
  }
}
