import { NextRequest, NextResponse } from "next/server";
import { verifyCareServerAccess } from "@/lib/care-auth";

export const dynamic = "force-dynamic";
export const revalidate = 0;

function handleBlockedCareRequest(request: NextRequest) {
  const auth = verifyCareServerAccess(request);
  if (!auth.authorized) {
    return NextResponse.json(
      {
        ok: false,
        cloudCareBlocked: auth.cloudCareBlocked,
        code: auth.code,
        error: auth.error,
      },
      {
        status: auth.status,
        headers: {
          "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
        },
      }
    );
  }

  return NextResponse.json(
    {
      ok: false,
      cloudCareBlocked: true,
      code: "CLOUD_CARE_AUTH_REQUIRED",
      error: "Cloud čuvanje za Negu i terapiju trenutno nije uključeno.",
    },
    {
      status: 503,
      headers: {
        "Cache-Control": "no-store, no-cache, must-revalidate, max-age=0",
      },
    }
  );
}

export async function GET(request: NextRequest) {
  return handleBlockedCareRequest(request);
}

export async function POST(request: NextRequest) {
  return handleBlockedCareRequest(request);
}

export async function PATCH(request: NextRequest) {
  return handleBlockedCareRequest(request);
}

export async function DELETE(request: NextRequest) {
  return handleBlockedCareRequest(request);
}
