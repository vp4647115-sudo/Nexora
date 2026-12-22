# Automation & Scheduled Jobs (`Automation.md`)

Handled by `AutomationService` (`@nestjs/schedule` + BullMQ + Redis):
- **Monthly Attendance Sheet Init** (`0 0 1 * *`): Prepares monthly division spreadsheets in Google Drive/Sheets.
- **Daily Reminders** (`0 8 * * *`): Queues pending fee and assignment deadline reminders.
- **Integration Health Check** (`0 * * * *`): Monitors Supabase, Firebase, Google Drive/Sheets, and Razorpay availability.
- **Retry & Dead-Letter Handling**: BullMQ retries failed jobs with exponential backoff (3 attempts, 5s base delay) and logs to `synchronization_logs`.
