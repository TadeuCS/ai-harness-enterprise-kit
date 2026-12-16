#!/usr/bin/env node
import path from "node:path";
import { McpServer } from "@modelcontextprotocol/sdk/server/mcp.js";
import { StdioServerTransport } from "@modelcontextprotocol/sdk/server/stdio.js";
import { z } from "zod";
import {
  checkSensitivePath,
  listAdrs,
  validateSddStructure,
} from "./governance.js";

const DEFAULT_REPO_ROOT = process.env.HARNESS_REPO_ROOT || process.cwd();

const server = new McpServer({
  name: "mcp-adr-governance",
  version: "1.0.0",
});

server.tool(
  "list_adrs",
  "Lists all Architecture Decision Records (ADRs) in docs/adr/ with ID, title, status, and date.",
  {
    docsDir: z
      .string()
      .optional()
      .describe("Optional path to the ADR directory. Defaults to <repoRoot>/docs/adr."),
  },
  async ({ docsDir }) => {
    const resolvedDir = docsDir
      ? path.resolve(docsDir)
      : path.resolve(DEFAULT_REPO_ROOT, "docs", "adr");

    const adrs = listAdrs(resolvedDir);
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ adrDir: resolvedDir, count: adrs.length, adrs }, null, 2),
        },
      ],
    };
  }
);

server.tool(
  "validate_sdd_structure",
  "Validates Spec-Driven Development (SDD) templates, GUIDELINES.md, ADRs, and optional feature spec.",
  {
    repoRoot: z
      .string()
      .optional()
      .describe("Optional repository root path. Defaults to HARNESS_REPO_ROOT or cwd."),
    featureName: z
      .string()
      .optional()
      .describe("Optional feature name (kebab-case) to validate docs/specs/<featureName>.md."),
  },
  async ({ repoRoot, featureName }) => {
    const resolvedRoot = repoRoot ? path.resolve(repoRoot) : path.resolve(DEFAULT_REPO_ROOT);
    const result = validateSddStructure(resolvedRoot, featureName);

    return {
      content: [
        {
          type: "text",
          text: JSON.stringify(result, null, 2),
        },
      ],
      isError: !result.valid,
    };
  }
);

server.tool(
  "check_sensitive_path",
  "Checks whether a file path is blocked by enterprise secret-protection security rules.",
  {
    filePath: z.string().describe("Target file path to evaluate against security policy."),
  },
  async ({ filePath }) => {
    const result = checkSensitivePath(filePath);
    return {
      content: [
        {
          type: "text",
          text: JSON.stringify({ filePath, ...result }, null, 2),
        },
      ],
    };
  }
);

async function main(): Promise<void> {
  const transport = new StdioServerTransport();
  await server.connect(transport);
}

main().catch((error: unknown) => {
  console.error("Fatal error starting mcp-adr-governance:", error);
  process.exit(1);
});
