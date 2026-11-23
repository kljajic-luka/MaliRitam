import { createHash } from "node:crypto";

export const DEFAULT_PARENT_PIN = "2026";

export function hashPin(pin: string): string {
  return createHash("sha256").update(pin.trim()).digest("hex");
}
