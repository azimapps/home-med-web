import { NextRequest, NextResponse } from "next/server";

// On the server this is http://127.0.0.1:8090 (same box as the API).
const BASE_URL = process.env.API_BASE_URL ?? "https://api.home-med.uz";

export async function GET(request: NextRequest) {
  const path = request.nextUrl.searchParams.get("path");
  if (!path) {
    return NextResponse.json({ error: "Missing path parameter" }, { status: 400 });
  }

  try {
    const res = await fetch(`${BASE_URL}${path}`, {
      headers: { "Content-Type": "application/json" },
    });
    const data = await res.json();
    return NextResponse.json(data, { status: res.status });
  } catch {
    return NextResponse.json({ error: "Failed to fetch from API" }, { status: 500 });
  }
}
