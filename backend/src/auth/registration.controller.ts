import { Body, Controller, Post } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsEmail, IsIn, IsInt, IsNotEmpty, IsOptional, IsString, Max, Min } from 'class-validator';
import { RegistrationService } from './registration.service';

class SendEmailOtpDto {
  @IsString() @IsNotEmpty() firebaseIdToken: string;
  @IsEmail() email: string;
}

class VerifyEmailOtpDto {
  @IsString() @IsNotEmpty() firebaseIdToken: string;
  @IsEmail() email: string;
  @IsString() @IsNotEmpty() code: string;
}

class SubmitRegistrationDto {
  @IsString() @IsNotEmpty() firebaseIdToken: string;
  @IsIn(['Student', 'Teacher']) role: 'Student' | 'Teacher';
  @IsString() @IsNotEmpty() username: string;
  @IsString() @IsNotEmpty() fullName: string;
  @IsEmail() email: string;
  @IsString() @IsNotEmpty() emailProof: string;
  @IsOptional() @IsString() enrollmentNumber?: string;
  @IsOptional() @IsString() employeeId?: string;
  @IsString() @IsNotEmpty() programmeId: string;
  @IsString() @IsNotEmpty() branchId: string;
  @IsString() @IsNotEmpty() academicYearId: string;
  @IsOptional() @IsInt() @Min(1) @Max(8) semesterNumber?: number;
  @IsOptional() @IsIn(['A', 'B', 'C', 'D']) division?: string;
}

@ApiTags('Registration')
@Controller('registration')
export class RegistrationController {
  constructor(private readonly registration: RegistrationService) {}

  @Post('email-otp/send')
  @ApiOperation({ summary: 'Send 6-digit email OTP bound to verified Firebase phone UID' })
  sendOtp(@Body() dto: SendEmailOtpDto) {
    return this.registration.sendEmailOtp(dto.firebaseIdToken, dto.email);
  }

  @Post('email-otp/verify')
  @ApiOperation({ summary: 'Verify 6-digit email OTP and issue proof token' })
  verifyOtp(@Body() dto: VerifyEmailOtpDto) {
    return this.registration.verifyEmailOtp(dto.firebaseIdToken, dto.email, dto.code);
  }

  @Post('submit')
  @ApiOperation({ summary: 'Submit completed registration for Admin/HOD approval (PENDING)' })
  submit(@Body() dto: SubmitRegistrationDto) {
    return this.registration.submitRegistration(dto);
  }
}
