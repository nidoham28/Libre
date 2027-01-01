import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, apikey, content-type, x-client-info",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

const supabaseUrl = Deno.env.get("SUPABASE_URL");
const supabaseAnonKey = Deno.env.get("SUPABASE_ANON_KEY");

if (!supabaseUrl || !supabaseAnonKey) {
  throw new Error("SUPABASE_URL and SUPABASE_ANON_KEY must be configured");
}

const uuidPattern =
  /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;

function jsonResponse(body: unknown, status: number): Response {
  return new Response(JSON.stringify(body), {
    status,
    headers: {
      ...corsHeaders,
      "Content-Type": "application/json",
    },
  });
}

Deno.serve(async (request: Request): Promise<Response> => {
  if (request.method === "OPTIONS") {
    return new Response(null, { headers: corsHeaders });
  }

  if (request.method !== "POST") {
    return jsonResponse({ error: "Method not allowed" }, 405);
  }

  if (!request.headers.get("content-type")?.includes("application/json")) {
    return jsonResponse({ error: "Content-Type must be application/json" }, 415);
  }

  const authorization = request.headers.get("authorization");
  if (!authorization?.startsWith("Bearer ")) {
    return jsonResponse({ error: "Authentication required" }, 401);
  }

  const supabase = createClient(supabaseUrl, supabaseAnonKey, {
    global: {
      headers: { Authorization: authorization },
    },
  });

  const { data: userData, error: authError } = await supabase.auth.getUser();
  if (authError || !userData.user) {
    return jsonResponse({ error: "Invalid authentication token" }, 401);
  }

  let body: unknown;
  try {
    body = await request.json();
  } catch {
    return jsonResponse({ error: "Request body must be valid JSON" }, 400);
  }

  if (
    typeof body !== "object" ||
    body === null ||
    !("content_id" in body) ||
    !("event_id" in body) ||
    typeof body.content_id !== "string" ||
    typeof body.event_id !== "string" ||
    !uuidPattern.test(body.content_id) ||
    !uuidPattern.test(body.event_id)
  ) {
    return jsonResponse({
      error: "content_id and event_id must be UUID strings",
    }, 400);
  }

  const { data: viewCount, error: rpcError } = await supabase.rpc(
    "record_content_view",
    {
      p_content_id: body.content_id,
      p_event_id: body.event_id,
    },
  );

  if (rpcError) {
    if (rpcError.code === "P0002") {
      return jsonResponse({ error: "Content is unavailable" }, 404);
    }
    console.error("Failed to record content view", rpcError.code);
    return jsonResponse({ error: "Unable to record content view" }, 500);
  }

  return jsonResponse({ view_count: viewCount }, 200);
});
