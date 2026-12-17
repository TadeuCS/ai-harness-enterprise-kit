import { defineConfig } from "vitest/config";

export default defineConfig({
  test: {
    coverage: {
      provider: "v8",
      // index.ts is the stdio wiring of the MCP server; the logic under test lives in governance.ts.
      include: ["src/governance.ts"],
      reporter: ["text", "json-summary", "lcov"],
      thresholds: { lines: 90, statements: 90, functions: 90 },
    },
  },
});
