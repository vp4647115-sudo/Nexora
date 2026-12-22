/**
 * Standalone Mobile API Gateway Adapter for NEXORA ERP.
 *
 * Bridges the Android app (`Authorization: Bearer <token>` or `Cookie: nxsession=<token>`)
 * to the existing Nexora Cloudflare D1 + Supabase + Google Drive backend without
 * requiring the private Sites `oai-authenticated-user-id` gateway header from untrusted clients.
 *
 * Deploy as a Cloudflare Worker with bindings:
 *   - DB (D1 Database)
 *   - WORKSPACE_OWNER_ID (secret/var identifying the institution workspace)
 *   - SUPABASE_URL, SUPABASE_PUBLISHABLE_KEY, NEXORA_SYNC_KEY
 *   - GOOGLE_CLIENT_ID, GOOGLE_CLIENT_SECRET, GOOGLE_DRIVE_FOLDER_ID
 *   - SMTP_HOST, SMTP_PORT, SMTP_USER, SMTP_PASSWORD, EMAIL_FROM_NAME
 */

export interface MobileGatewayEnv {
  DB: D1Database;
  WORKSPACE_OWNER_ID: string;
  UPSTREAM_ORIGIN?: string;
}

export default {
  async fetch(request: Request, env: MobileGatewayEnv): Promise<Response> {
    const url = new URL(request.url);
    if (request.method === 'OPTIONS') {
      return new Response(null, {
        status: 204,
        headers: {
          'Access-Control-Allow-Origin': '*',
          'Access-Control-Allow-Methods': 'GET, POST, OPTIONS',
          'Access-Control-Allow-Headers': 'Content-Type, Authorization, x-nexora-upload',
        },
      });
    }

    if (!url.pathname.startsWith('/api/data') && !url.pathname.startsWith('/api/drive/callback')) {
      return Response.json({ error: 'Not found' }, { status: 404 });
    }

    const headers = new Headers(request.headers);
    // Inject trusted server-side workspace owner ID; strip any client-supplied value.
    headers.set('oai-authenticated-user-id', env.WORKSPACE_OWNER_ID);

    // Normalize Authorization: Bearer <64-hex> into nxsession cookie for upstream route.ts
    const auth = headers.get('authorization');
    if (auth?.startsWith('Bearer ')) {
      const token = auth.slice(7).trim();
      if (/^[a-f0-9]{64}$/.test(token)) {
        const existingCookie = headers.get('cookie') || '';
        headers.set(
          'cookie',
          existingCookie ? `${existingCookie}; nxsession=${token}` : `nxsession=${token}`,
        );
      }
    }

    if (env.UPSTREAM_ORIGIN) {
      const target = new URL(url.pathname + url.search, env.UPSTREAM_ORIGIN);
      const proxied = new Request(target.toString(), {
        method: request.method,
        headers,
        body: request.body,
      });
      return fetch(proxied);
    }

    return Response.json(
      { error: 'Configure UPSTREAM_ORIGIN or mount route.ts handler directly.' },
      { status: 501 },
    );
  },
};
