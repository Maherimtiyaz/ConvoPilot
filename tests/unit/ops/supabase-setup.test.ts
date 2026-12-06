import { readFileSync } from "node:fs";

import { describe, expect, it } from "vitest";

import { buildSetupSql, OUTPUT } from "../../../scripts/ops/build-supabase-setup.mjs";

describe("docs/operations/supabase-setup.sql", () => {
  it("is up to date with supabase/migrations (run: node scripts/ops/build-supabase-setup.mjs)", () => {
    const { sql } = buildSetupSql() as { sql: string };
    expect(readFileSync(OUTPUT as string, "utf8")).toBe(sql);
  });

  it("runs as one transaction and refuses a project that already has tables", () => {
    const { sql } = buildSetupSql() as { sql: string };
    expect(sql.match(/^begin;$/gm)).toHaveLength(1);
    expect(sql.match(/^commit;$/gm)).toHaveLength(1);
    expect(sql).toContain("already has tables in the public schema");
  });
});
