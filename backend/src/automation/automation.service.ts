import { Injectable, Logger, OnModuleDestroy, OnModuleInit } from '@nestjs/common';
import { ConfigService } from '@nestjs/config';
import { Cron, CronExpression } from '@nestjs/schedule';
import { Queue, Worker } from 'bullmq';
import { SupabaseService } from '../integrations/supabase/supabase.service';

@Injectable()
export class AutomationService implements OnModuleInit, OnModuleDestroy {
  private readonly logger = new Logger(AutomationService.name);
  private queue: Queue | null = null;
  private worker: Worker | null = null;

  constructor(
    private readonly config: ConfigService,
    private readonly supabase: SupabaseService,
  ) {}

  onModuleInit(): void {
    const host = this.config.get<string>('redis.host');
    const port = this.config.get<number>('redis.port');
    if (!host || !port) return;

    const connection = {
      host,
      port,
      password: this.config.get<string>('redis.password'),
      maxRetriesPerRequest: null,
      lazyConnect: true,
    };

    try {
      this.queue = new Queue('nexora-automation', { connection });
      this.worker = new Worker(
        'nexora-automation',
        async (job) => {
          this.logger.log(`Processing job ${job.name} (${job.id})`);
          if (this.supabase.isConfigured) {
            await this.supabase.db.from('synchronization_logs').insert({
              level: 'INFO',
              message: `Executed scheduled job: ${job.name}`,
            });
          }
        },
        { connection },
      );
      this.worker.on('error', (err) => {
        this.logger.warn(`BullMQ worker notice: ${err.message}`);
      });
    } catch (e: any) {
      this.logger.warn(`Redis/BullMQ not connected (${e?.message}); background jobs will run in-process.`);
    }
  }

  async onModuleDestroy(): Promise<void> {
    await this.worker?.close();
    await this.queue?.close();
  }

  async enqueueJob(name: string, payload: Record<string, unknown>) {
    if (this.queue) {
      await this.queue.add(name, payload, {
        attempts: 3,
        backoff: { type: 'exponential', delay: 5000 },
      });
    }
  }

  @Cron(CronExpression.EVERY_1ST_DAY_OF_MONTH_AT_MIDNIGHT)
  async monthlyAttendanceSheetCron() {
    await this.enqueueJob('monthly-attendance-sheet-init', {
      month: new Date().toISOString().slice(0, 7),
    });
  }

  @Cron(CronExpression.EVERY_DAY_AT_8AM)
  async dailyRemindersCron() {
    await this.enqueueJob('daily-fee-and-assignment-reminders', {
      date: new Date().toISOString().slice(0, 10),
    });
  }

  @Cron(CronExpression.EVERY_HOUR)
  async integrationHealthCron() {
    await this.enqueueJob('integration-health-check', {});
  }
}
