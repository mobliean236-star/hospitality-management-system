import { createClient } from "npm:@supabase/supabase-js@2";

const corsHeaders = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers": "authorization, x-client-info, apikey, content-type",
  "Access-Control-Allow-Methods": "POST, OPTIONS",
};

Deno.serve(async (req: Request) => {
  if (req.method === "OPTIONS") {
    return new Response("ok", { headers: corsHeaders });
  }
  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }

  try {
    const authorization = req.headers.get("Authorization");
    if (!authorization) throw new Error("Authentication required.");

    const supabaseUrl = Deno.env.get("SUPABASE_URL");
    const anonKey = Deno.env.get("SUPABASE_ANON_KEY");
    const resendKey = Deno.env.get("RESEND_API_KEY");
    const from = Deno.env.get("DAILY_REPORT_FROM");
    if (!supabaseUrl || !anonKey || !resendKey || !from) {
      throw new Error("Email service is not fully configured in Supabase Secrets.");
    }

    const supabase = createClient(supabaseUrl, anonKey, {
      global: { headers: { Authorization: authorization } },
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const { data: { user }, error: authError } = await supabase.auth.getUser();
    if (authError || !user) throw new Error("Your session is invalid. Please sign in again.");

    const { data: profile, error: profileError } = await supabase
      .from("profiles")
      .select("role, is_active")
      .eq("user_id", user.id)
      .maybeSingle();
    if (profileError || !profile || !profile.is_active || profile.role !== "owner") {
      throw new Error("Only an active MAISON Owner can send daily reports.");
    }

    const body = await req.json();
    const date = String(body.business_date || "");
    const html = String(body.html || "");
    if (!/^\\d{4}-\\d{2}-\\d{2}$/.test(date)) throw new Error("A valid report date is required.");
    if (!html || html.length > 500000) throw new Error("The report content is missing or too large.");

    const recipient = "mobliean236@gmail.com";
    const response = await fetch("https://api.resend.com/emails", {
      method: "POST",
      headers: {
        "Authorization": `Bearer ${resendKey}`,
        "Content-Type": "application/json",
      },
      body: JSON.stringify({
        from,
        to: [recipient],
        subject: `MAISON Daily Operations Report — ${date}`,
        html,
      }),
    });

    const result = await response.json();
    if (!response.ok) {
      throw new Error(result.message || result.error || "Resend could not send the email.");
    }

    return new Response(JSON.stringify({ success: true, id: result.id, sent_to: recipient }), {
      status: 200, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  } catch (error) {
    const message = error instanceof Error ? error.message : "Unexpected email error.";
    return new Response(JSON.stringify({ error: message }), {
      status: 400, headers: { ...corsHeaders, "Content-Type": "application/json" },
    });
  }
});
