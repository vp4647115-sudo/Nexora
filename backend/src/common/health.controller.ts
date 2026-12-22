import { Controller, Get } from '@nestjs/common';
import { ApiOperation, ApiTags } from '@nestjs/swagger';

@ApiTags('Health')
@Controller()
export class HealthController {
  @Get('/')
  @ApiOperation({ summary: 'Root API status endpoint' })
  root() {
    return {
      status: 'ok',
      service: 'NEXORA College ERP API',
      version: 'v1',
      apiBase: '/api/v1',
      docs: '/api/docs',
      health: '/api/v1/health',
    };
  }

  @Get('health')
  @ApiOperation({ summary: 'Health check endpoint' })
  health() {
    return {
      status: 'ok',
      timestamp: new Date().toISOString(),
    };
  }
}
