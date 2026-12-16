import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { afterEach, describe, expect, it } from "vitest";
import {
  checkSensitivePath,
  listAdrs,
  validateSddStructure,
} from "../src/governance.js";

const tempDirs: string[] = [];

function createTempRepo(): string {
  const dir = fs.mkdtempSync(path.join(os.tmpdir(), "harness-gov-test-"));
  tempDirs.push(dir);
  return dir;
}

function writeTestFile(root: string, relativePath: string, content: string): void {
  const fullPath = path.join(root, relativePath);
  fs.mkdirSync(path.dirname(fullPath), { recursive: true });
  fs.writeFileSync(fullPath, content, "utf8");
}

afterEach(() => {
  while (tempDirs.length > 0) {
    const dir = tempDirs.pop();
    if (dir && fs.existsSync(dir)) {
      fs.rmSync(dir, { recursive: true, force: true });
    }
  }
});

describe("listAdrs", () => {
  it("returns empty array when ADR directory does not exist", () => {
    const repo = createTempRepo();
    expect(listAdrs(path.join(repo, "docs", "adr"))).toEqual([]);
  });

  it("ignores template files and parses numbered ADRs sorted by ID", () => {
    const repo = createTempRepo();
    const adrDir = path.join(repo, "docs", "adr");

    writeTestFile(repo, "docs/adr/_template-adr.md", "# ADR NNNN: Template\n");
    writeTestFile(
      repo,
      "docs/adr/0002-sast-gates.md",
      "# ADR 0002: SAST Gates\n\n- **Status**: Proposto\n- **Data**: 2026-12-17\n"
    );
    writeTestFile(
      repo,
      "docs/adr/0001-multi-harness.md",
      "# ADR 0001: Multi-Harness\n\n- **Status**: Aceito\n- **Data**: 2026-12-16\n"
    );

    const result = listAdrs(adrDir);
    expect(result).toHaveLength(2);
    expect(result[0]).toEqual({
      id: "0001",
      title: "ADR 0001: Multi-Harness",
      status: "Aceito",
      date: "2026-12-16",
      filename: "0001-multi-harness.md",
    });
    expect(result[1].id).toBe("0002");
  });
});

describe("validateSddStructure", () => {
  it("fails when required governance files and ADRs are missing", () => {
    const repo = createTempRepo();
    const result = validateSddStructure(repo);

    expect(result.valid).toBe(false);
    expect(result.missingRequiredFiles).toEqual([
      "GUIDELINES.md",
      "docs/specs/_template-spec.md",
      "docs/adr/_template-adr.md",
    ]);
    expect(result.adrCount).toBe(0);
    expect(result.errors.length).toBeGreaterThanOrEqual(4);
  });

  it("passes when governance files, ADR, and valid feature spec exist", () => {
    const repo = createTempRepo();
    writeTestFile(repo, "GUIDELINES.md", "# Guidelines\n");
    writeTestFile(repo, "docs/specs/_template-spec.md", "# Spec Template\n");
    writeTestFile(repo, "docs/adr/_template-adr.md", "# ADR Template\n");
    writeTestFile(
      repo,
      "docs/adr/0001-initial.md",
      "# ADR 0001: Initial\n\n- **Status**: Aceito\n- **Data**: 2026-12-16\n"
    );
    writeTestFile(
      repo,
      "docs/specs/nexus-sync.md",
      "# Spec: Nexus Sync\n\n## Critérios de Aceite\n- [ ] Validado\n"
    );

    const result = validateSddStructure(repo, "nexus-sync");
    expect(result.valid).toBe(true);
    expect(result.missingRequiredFiles).toEqual([]);
    expect(result.adrCount).toBe(1);
    expect(result.featureSpecValid).toBe(true);
    expect(result.errors).toEqual([]);
  });

  it("fails when requested feature spec is missing", () => {
    const repo = createTempRepo();
    writeTestFile(repo, "GUIDELINES.md", "# Guidelines\n");
    writeTestFile(repo, "docs/specs/_template-spec.md", "# Spec Template\n");
    writeTestFile(repo, "docs/adr/_template-adr.md", "# ADR Template\n");
    writeTestFile(repo, "docs/adr/0001-initial.md", "# ADR 0001: Initial\n");

    const result = validateSddStructure(repo, "non-existent-feature");
    expect(result.valid).toBe(false);
    expect(result.featureSpecValid).toBe(false);
    expect(result.errors).toContain(
      "Missing feature specification: docs/specs/non-existent-feature.md"
    );
  });
});

describe("checkSensitivePath", () => {
  it("blocks .env, private keys, and secrets directories", () => {
    expect(checkSensitivePath(".env").allowed).toBe(false);
    expect(checkSensitivePath("config/.env.production").allowed).toBe(false);
    expect(checkSensitivePath("certs/server.pem").allowed).toBe(false);
    expect(checkSensitivePath("keys/deploy.key").allowed).toBe(false);
    expect(checkSensitivePath("secrets/api-token.txt").allowed).toBe(false);
  });

  it("allows .env.example and regular source/documentation files", () => {
    expect(checkSensitivePath(".env.example").allowed).toBe(true);
    expect(checkSensitivePath("src/governance.ts").allowed).toBe(true);
    expect(checkSensitivePath("docs/adr/0001-initial.md").allowed).toBe(true);
  });
});
