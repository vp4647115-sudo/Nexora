import { Injectable } from '@nestjs/common';
import { SupabaseService } from '../integrations/supabase/supabase.service';

@Injectable()
export class AuditService {
  constructor(private readonly supabase: SupabaseService) {}

  async log(params: {
    actorUserId?: string;
    actorRole?: string;
    action: string;
    resourceType: string;
    resourceId?: string;
    metadata?: Record<string, unknown>;
    ipAddress?: string;
  }): Promise<void> {
    if (!this.supabase.isConfigured) return;
    await this.supabase.db.from('audit_logs').insert({
      actor_user_id: params.actorUserId ?? null,
      actor_role: params.actorRole ?? null,
      action: params.action,
      resource_type: params.resourceType,
      resource_id: params.resourceId ?? null,
      metadata: params.metadata ?? {},
      ip_address: params.ipAddress ?? null,
    });
  }
}
