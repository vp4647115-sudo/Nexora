import { Body, Controller, Get, Post, Query, UseGuards } from '@nestjs/common';
import { ApiBearerAuth, ApiOperation, ApiTags } from '@nestjs/swagger';
import { AuthenticatedUser, CurrentUser, Roles } from '../common/decorators/auth.decorators';
import { SupabaseService } from '../integrations/supabase/supabase.service';
import { FirebaseAuthGuard, RolesGuard } from '../security/auth.guards';

@ApiTags('Extensions')
@ApiBearerAuth()
@UseGuards(FirebaseAuthGuard, RolesGuard)
@Controller('extensions')
export class ExtensionsController {
  constructor(private readonly supabase: SupabaseService) {}

  @Get('library/books')
  @ApiOperation({ summary: 'Search centralized digital & physical library catalog' })
  async books(@Query('q') q = '') {
    const { data } = await this.supabase.db
      .from('library_books')
      .select('*')
      .ilike('title', `%${q.trim()}%`)
      .limit(50);
    return data || [];
  }

  @Post('library/books')
  @Roles('Admin', 'Teacher')
  @ApiOperation({ summary: 'Add book to centralized library' })
  async addBook(@Body() body: Record<string, unknown>) {
    const { data } = await this.supabase.db.from('library_books').insert(body).select('*').single();
    return data;
  }

  @Get('chat/threads')
  @ApiOperation({ summary: 'List secure student-teacher chat threads' })
  async threads(@CurrentUser() user: AuthenticatedUser) {
    const { data } = await this.supabase.db
      .from('chat_threads')
      .select('*')
      .or(`student_user_id.eq.${user.id},teacher_user_id.eq.${user.id}`);
    return data || [];
  }

  @Post('chat/messages')
  @ApiOperation({ summary: 'Send message in authorized student-teacher thread' })
  async sendMessage(
    @CurrentUser() user: AuthenticatedUser,
    @Body() body: { threadId: string; text: string },
  ) {
    const { data } = await this.supabase.db
      .from('chat_messages')
      .insert({ thread_id: body.threadId, sender_user_id: user.id, body: body.text })
      .select('*')
      .single();
    return data;
  }

  @Get('hostel')
  @ApiOperation({ summary: 'Get student hostel allocation' })
  async hostel(@CurrentUser() user: AuthenticatedUser) {
    const { data } = await this.supabase.db
      .from('hostel_allocations')
      .select('*')
      .eq('student_id', user.profileId)
      .maybeSingle();
    return data;
  }

  @Get('transport')
  @ApiOperation({ summary: 'List college transport routes' })
  async transport() {
    const { data } = await this.supabase.db.from('transport_routes').select('*');
    return data || [];
  }

  @Get('parent/students')
  @Roles('Parent', 'Admin')
  @ApiOperation({ summary: 'List verified guardian-linked students' })
  async guardianStudents(@CurrentUser() user: AuthenticatedUser) {
    const { data } = await this.supabase.db
      .from('guardian_links')
      .select('*, student_profiles(*)')
      .eq('parent_user_id', user.id)
      .eq('verified', true);
    return data || [];
  }

  @Post('assistant/attendance-projection')
  @ApiOperation({ summary: 'Non-punitive advisory attendance projection helper' })
  projectAttendance(
    @Body() body: { attended: number; total: number; targetPct?: number; remainingLectures?: number },
  ) {
    const target = (body.targetPct ?? 75) / 100;
    const currentPct = body.total > 0 ? Math.round((1000 * body.attended) / body.total) / 10 : 0;
    let needed = 0;
    while ((body.attended + needed) / (body.total + needed || 1) < target && needed < 500) {
      needed++;
    }
    return {
      advisoryOnly: true,
      currentPercentage: currentPct,
      targetPercentage: target * 100,
      consecutiveClassesNeeded: currentPct >= target * 100 ? 0 : needed,
      note: 'Advisory projection only; no automated academic actions are taken.',
    };
  }
}
