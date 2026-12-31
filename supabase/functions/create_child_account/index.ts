import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const cors = {
  "Access-Control-Allow-Origin": "*",
  "Access-Control-Allow-Headers":
    "authorization, x-client-info, apikey, content-type",
};

Deno.serve(async (request) => {
  if (request.method === "OPTIONS") {
    return new Response("ok", { headers: cors });
  }
  try {
    const body = await request.json();
    const {
      name,
      email,
      password,
      guardian_email,
      guardian_password,
    } = body;
    if (!name || !email || !password || !guardian_email || !guardian_password) {
      return new Response(
        JSON.stringify({ error: "Missing required fields." }),
        { status: 400, headers: cors },
      );
    }
    const url = Deno.env.get("SUPABASE_URL")!;
    const anon = Deno.env.get("SUPABASE_ANON_KEY")!;
    const service = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;
    const publicClient = createClient(url, anon);
    const guardianAuth = await publicClient.auth.signInWithPassword({
      email: guardian_email,
      password: guardian_password,
    });
    if (guardianAuth.error || !guardianAuth.data.user) {
      return new Response(
        JSON.stringify({ error: "Guardian credentials are incorrect." }),
        { status: 401, headers: cors },
      );
    }
    const admin = createClient(url, service, {
      auth: { persistSession: false, autoRefreshToken: false },
    });
    const guardianProfile = await admin
      .from("profiles")
      .select("role")
      .eq("id", guardianAuth.data.user.id)
      .single();
    if (guardianProfile.error || guardianProfile.data.role !== "guardian") {
      return new Response(
        JSON.stringify({ error: "Guardian account is not authorized." }),
        { status: 403, headers: cors },
      );
    }
    const created = await admin.auth.admin.createUser({
      email,
      password,
      email_confirm: true,
      user_metadata: { name, role: "child" },
    });
    if (created.error || !created.data.user) {
      return new Response(
        JSON.stringify({ error: "Child account creation failed." }),
        { status: 409, headers: cors },
      );
    }
    const childId = created.data.user.id;
    await admin.from("profiles").upsert({
      id: childId,
      email,
      name,
      role: "child",
    });
    await admin.from("child_guardian_links").insert({
      guardian_id: guardianAuth.data.user.id,
      child_id: childId,
    });
    const childAuth = await publicClient.auth.signInWithPassword({
      email,
      password,
    });
    if (childAuth.error || !childAuth.data.session) {
      return new Response(
        JSON.stringify({ error: "Child session creation failed." }),
        { status: 500, headers: cors },
      );
    }
    return new Response(
      JSON.stringify({
        refresh_token: childAuth.data.session.refresh_token,
      }),
      { status: 200, headers: cors },
    );
  } catch (_error) {
    return new Response(
      JSON.stringify({ error: "Secure child creation failed." }),
      { status: 500, headers: cors },
    );
  }
});
