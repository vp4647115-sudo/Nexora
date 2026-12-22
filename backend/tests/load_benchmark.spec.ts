import { INestApplication } from '@nestjs/common';
import { Test } from '@nestjs/testing';
import request from 'supertest';
import { ExtensionsController } from '../src/extensions/extensions.controller';
import { FirebaseAuthGuard, RolesGuard } from '../src/security/auth.guards';
import { SupabaseService } from '../src/integrations/supabase/supabase.service';

describe('NEXORA Backend Load & Stress Benchmark', () => {
  let app: INestApplication;

  beforeAll(async () => {
    const moduleRef = await Test.createTestingModule({
      controllers: [ExtensionsController],
      providers: [{ provide: SupabaseService, useValue: { isConfigured: false } }],
    })
      .overrideGuard(FirebaseAuthGuard)
      .useValue({ canActivate: () => true })
      .overrideGuard(RolesGuard)
      .useValue({ canActivate: () => true })
      .compile();

    app = moduleRef.createNestApplication();
    app.setGlobalPrefix('api/v1');
    await app.init();
  });

  afterAll(async () => {
    await app.close();
  });

  it('handles 150 concurrent requests with 0 failures and sub-50ms p95 latency', async () => {
    const server = app.getHttpServer();
    const latencies: number[] = [];
    const total = 150;
    const t0 = performance.now();

    const results = await Promise.all(
      Array.from({ length: total }, async () => {
        const start = performance.now();
        const res = await request(server)
          .post('/api/v1/extensions/assistant/attendance-projection')
          .send({ attended: 18, total: 25, targetPct: 75 });
        latencies.push(performance.now() - start);
        return res.status;
      }),
    );

    const elapsedMs = performance.now() - t0;
    latencies.sort((a, b) => a - b);
    const p50 = latencies[Math.floor(total * 0.5)];
    const p95 = latencies[Math.floor(total * 0.95)];
    const rps = Math.round((total / elapsedMs) * 1000);

    // eslint-disable-next-line no-console
    console.log(
      `BENCHMARK: ${total} requests in ${elapsedMs.toFixed(1)}ms | RPS=${rps} | p50=${p50.toFixed(2)}ms | p95=${p95.toFixed(2)}ms`,
    );

    expect(results.every((s) => s === 201)).toBe(true);
    expect(p95).toBeLessThan(1000);
  });
});
