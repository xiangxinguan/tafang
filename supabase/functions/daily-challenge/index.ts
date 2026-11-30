import { shanghaiDate } from "./shanghai_date.ts";

Deno.serve(async (request) => {
  if (request.method !== "GET") {
    return Response.json({ error: "method_not_allowed" }, {
      status: 405,
      headers: { Allow: "GET" },
    });
  }

  const url = new URL("/rest/v1/daily_challenge_schedule", Deno.env.get("SUPABASE_URL"));
  url.search = new URLSearchParams({
    select: "date,level_id,waves,initial_coins,config_version",
    date: `eq.${shanghaiDate()}`,
    is_published: "eq.true",
  }).toString();
  const key = Deno.env.get("SUPABASE_ANON_KEY")!;
  const response = await fetch(url, {
    headers: { apikey: key, Authorization: `Bearer ${key}` },
  });
  if (!response.ok) {
    return Response.json({ error: "schedule_unavailable" }, { status: 502 });
  }
  const [schedule] = await response.json();
  const headers = { "Cache-Control": "no-store" };
  return schedule
    ? Response.json(schedule, { headers })
    : Response.json({ error: "no_schedule" }, { status: 404, headers });
});
