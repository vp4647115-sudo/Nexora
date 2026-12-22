import { Body, Controller, Get, Post, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { IsNotEmpty, IsOptional, IsString } from 'class-validator';
import { AuthenticatedUser, CurrentUser } from '../common/decorators/auth.decorators';
import { FirebaseAuthGuard } from '../security/auth.guards';
import { AuthService } from './auth.service';

class ResolveLoginDto {
  @IsString()
  @IsNotEmpty()
  role: string;

  @IsString()
  @IsNotEmpty()
  identifier: string;
}

class RegisterDeviceDto {
  @IsString()
  @IsNotEmpty()
  fcmToken: string;

  @IsString()
  @IsNotEmpty()
  deviceId: string;

  @IsOptional()
  @IsString()
  appVersion?: string;
}

@ApiTags('Auth')
@Controller('auth')
export class AuthController {
  constructor(private readonly authService: AuthService) {}

  @Post('resolve-identifier')
  @ApiOperation({ summary: 'Resolve DEN ID / SIP ID / Admin ID / username to Firebase login email' })
  resolveIdentifier(@Body() dto: ResolveLoginDto) {
    return this.authService.resolveIdentifier(dto.role, dto.identifier);
  }

  @Get('me')
  @UseGuards(FirebaseAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Return authenticated user profile and role metadata' })
  me(@CurrentUser() user: AuthenticatedUser) {
    return user;
  }

  @Post('device')
  @UseGuards(FirebaseAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Register Android FCM device token' })
  registerDevice(
    @CurrentUser() user: AuthenticatedUser,
    @Body() dto: RegisterDeviceDto,
  ) {
    return this.authService.registerDevice(user, dto);
  }

  @Post('logout')
  @UseGuards(FirebaseAuthGuard)
  @ApiBearerAuth()
  @ApiOperation({ summary: 'Revoke Firebase refresh tokens and log audit event' })
  logout(@CurrentUser() user: AuthenticatedUser) {
    return this.authService.logout(user);
  }
}
