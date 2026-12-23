import { Global, Module } from '@nestjs/common';
import { FirebaseService } from './firebase/firebase.service';
import { SupabaseService } from './supabase/supabase.service';
import { GoogleDriveService } from './google-drive/google-drive.service';
import { GoogleSheetsService } from './google-sheets/google-sheets.service';
import { RazorpayService } from './razorpay/razorpay.service';
import { AuditService } from '../security/audit.service';
import { EmailService } from './email/email.service';

@Global()
@Module({
  providers: [
    FirebaseService,
    SupabaseService,
    GoogleDriveService,
    GoogleSheetsService,
    RazorpayService,
    AuditService,
    EmailService,
  ],
  exports: [
    FirebaseService,
    SupabaseService,
    GoogleDriveService,
    GoogleSheetsService,
    RazorpayService,
    AuditService,
    EmailService,
  ],
})
export class IntegrationsModule {}
