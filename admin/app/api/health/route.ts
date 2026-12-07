import { NextResponse } from "next/server";

export const dynamic = "force-dynamic";

export async function GET() {
  const supabaseUrl = process.env.NEXT_PUBLIC_SUPABASE_URL;
  const supabaseKey =
    process.env.SUPABASE_SERVICE_ROLE_KEY ||
    process.env.NEXT_PUBLIC_SUPABASE_ANON_KEY;

  if (!supabaseUrl || !supabaseKey) {
    return NextResponse.json(
      { ok: false, error: "Supabase env vars not configured" },
      { status: 500 }
    );
  }

  try {
    // Query read-only super ringan agar Supabase Free Plan tidak auto-pause (batas 7 hari)
    const res = await fetch(`${supabaseUrl}/rest/v1/invoice_types?select=id&limit=1`, {
      method: "GET",
      headers: {
        apikey: supabaseKey,
        ...(supabaseKey.startsWith("sb_") ? {} : { Authorization: `Bearer ${supabaseKey}` }),
      },
      cache: "no-store",
    });

    if (!res.ok) {
      return NextResponse.json(
        { ok: false, database: "error", status: res.status },
        { status: 500 }
      );
    }

    return NextResponse.json({
      ok: true,
      database: "active",
      timestamp: new Date().toISOString(),
    });
  } catch (err: unknown) {
    const message = err instanceof Error ? err.message : "Unknown error";
    return NextResponse.json(
      { ok: false, database: "unreachable", error: message },
      { status: 500 }
    );
  }
}
