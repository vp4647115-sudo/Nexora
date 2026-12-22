import { Injectable, Logger } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { createClient, SupabaseClient } from '@supabase/supabase-js';

@Injectable()
export class SupabaseService {
  private readonly logger = new Logger(SupabaseService.name);
  private client: SupabaseClient | null = null;

  constructor(private readonly config: ConfigService) {
    const url = this.config.get<string>('supabase.url');
    const serviceKey = this.config.get<string>('supabase.serviceRoleKey');
    if (url && serviceKey && !serviceKey.includes('replace-with')) {
      this.client = createClient(url, serviceKey, {
        auth: { persistSession: false, autoRefreshToken: false },
      });
    } else {
      this.logger.warn('Supabase service-role credentials not configured.');
    }
  }

  get isConfigured(): boolean {
    return this.client !== null;
  }

  get db(): SupabaseClient {
    if (!this.client) {
      throw new Error('Supabase client is not configured on the server.');
    }
    return this.client;
  }
}
