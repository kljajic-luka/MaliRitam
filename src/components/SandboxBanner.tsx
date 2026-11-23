"use client";

import React, { useState } from "react";
import { FlaskConical, RotateCcw } from "lucide-react";
import { getWorkspace } from "@/lib/workspace";

interface SandboxBannerProps {
  onReset: () => Promise<void>;
}

/** Prikazuje se samo kada je aktivan ?prostor=<slug> (test poligon). */
export function SandboxBanner({ onReset }: SandboxBannerProps) {
  const [busy, setBusy] = useState(false);
  const ws = getWorkspace();
  if (!ws.isSandbox) return null;

  return (
    <div
      data-testid="sandbox-banner"
      className="w-full flex justify-center px-3 pt-2 safe-top"
    >
      <div className="inline-flex max-w-full items-center gap-2 rounded-full bg-[var(--terracotta-soft)] border border-[var(--terracotta)]/30 pl-3 pr-1 py-1 text-xs sm:text-sm text-[var(--terracotta-text)] shadow-[var(--shadow-soft)]">
        <FlaskConical className="w-4 h-4 shrink-0" strokeWidth={1.75} aria-hidden="true" />
        <span className="font-semibold truncate">
          Test poligon (odvojen od sestrinih podataka)
        </span>
        <button
          type="button"
          disabled={busy}
          onClick={async () => {
            setBusy(true);
            try {
              await onReset();
            } finally {
              setBusy(false);
            }
          }}
          className="inline-flex items-center gap-1 shrink-0 rounded-full bg-[var(--surface)] border border-[var(--terracotta)]/35 px-3 py-1 font-semibold text-[var(--text)] hover:border-[var(--terracotta)] disabled:opacity-60 cursor-pointer"
        >
          <RotateCcw className="w-3.5 h-3.5" strokeWidth={2} aria-hidden="true" />
          <span>{busy ? "Brisanje…" : "Resetuj test podatke"}</span>
        </button>
      </div>
    </div>
  );
}
