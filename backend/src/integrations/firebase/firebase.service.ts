import { Injectable, Logger, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import * as admin from 'firebase-admin';

@Injectable()
export class FirebaseService implements OnModuleInit {
  private readonly logger = new Logger(FirebaseService.name);
  private app: admin.app.App | null = null;

  constructor(private readonly config: ConfigService) {}

  onModuleInit(): void {
    const projectId = this.config.get<string>('firebase.projectId');
    const clientEmail = this.config.get<string>('firebase.clientEmail');
    const privateKey = this.config.get<string>('firebase.privateKey');

    if (!projectId || !clientEmail || !privateKey || privateKey.includes('REPLACE')) {
      this.logger.warn('Firebase Admin credentials not configured; Firebase operations will require env setup.');
      return;
    }

    this.app = admin.apps.length
      ? admin.apps[0]!
      : admin.initializeApp({
          credential: admin.credential.cert({ projectId, clientEmail, privateKey }),
        });
  }

  get isConfigured(): boolean {
    return this.app !== null;
  }

  async verifyIdToken(idToken: string): Promise<admin.auth.DecodedIdToken> {
    if (!this.app) {
      throw new Error('Firebase Admin is not configured on the server.');
    }
    return this.app.auth().verifyIdToken(idToken, true);
  }

  async setUserClaims(uid: string, claims: Record<string, unknown>): Promise<void> {
    if (!this.app) return;
    await this.app.auth().setCustomUserClaims(uid, claims);
  }

  async updatePassword(uid: string, newPassword: string): Promise<void> {
    if (!this.app) return;
    await this.app.auth().updateUser(uid, { password: newPassword });
  }

  async setAccountDisabled(uid: string, disabled: boolean): Promise<void> {
    if (!this.app) return;
    await this.app.auth().updateUser(uid, { disabled });
    if (disabled) {
      await this.app.auth().revokeRefreshTokens(uid);
    }
  }

  async revokeTokens(uid: string): Promise<void> {
    if (!this.app) return;
    await this.app.auth().revokeRefreshTokens(uid);
  }

  async sendPushNotification(
    tokens: string[],
    payload: { title: string; body: string; data?: Record<string, string> },
  ): Promise<{ successCount: number; failureCount: number }> {
    if (!this.app || tokens.length === 0) {
      return { successCount: 0, failureCount: 0 };
    }
    const response = await this.app.messaging().sendEachForMulticast({
      tokens,
      notification: { title: payload.title, body: payload.body },
      data: payload.data,
      android: {
        priority: 'high',
        notification: { channelId: 'nexora_notices' },
      },
    });
    return {
      successCount: response.successCount,
      failureCount: response.failureCount,
    };
  }
}
