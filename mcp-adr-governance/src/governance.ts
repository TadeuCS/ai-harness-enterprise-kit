import fs from "node:fs";
import path from "node:path";

export interface AdrSummary {
  id: string;
  title: string;
  status: string;
  date: string;
  filename: string;
}

export interface SddValidationResult {
  valid: boolean;
  repoRoot: string;
  missingRequiredFiles: string[];
  adrCount: number;
  featureSpecPath?: string;
  featureSpecValid?: boolean;
  errors: string[];
}

export interface SensitivePathResult {
  allowed: boolean;
  reason?: string;
}

const ADR_FILENAME_PATTERN = /^(\d{4})-[a-z0-9-]+\.md$/i;

const REQUIRED_GOVERNANCE_FILES = [
  "GUIDELINES.md",
  "docs/specs/_template-spec.md",
  "docs/adr/_template-adr.md",
];

const SENSITIVE_BASENAMES = new Set([
  ".env",
  ".env.local",
  ".env.production",
  ".env.staging",
  "id_rsa",
  "id_ed25519",
]);

const SENSITIVE_EXTENSIONS = [".pem", ".key", ".p12", ".pfx"];

/**
 * Extracts a markdown metadata field (e.g. "- **Status**: Aceito") from file content.
 */
function extractMetadataField(content: string, fieldName: string): string {
  const escaped = fieldName.replace(/[.*+?^${}()|[\]\\]/g, "\\$&");
  // nosemgrep: javascript.lang.security.audit.detect-non-literal-regexp.detect-non-literal-regexp -- fieldName is regex-escaped above (false positive)
  const regex = new RegExp(`^\\s*-\\s*\\*\\*${escaped}\\*\\*:\\s*(.+)$`, "im");
  const match = content.match(regex);
  return match ? match[1].trim() : "Unknown";
}

/**
 * Extracts the first H1 heading from markdown content.
 */
function extractH1Title(content: string, fallback: string): string {
  const match = content.match(/^#\s+(.+)$/m);
  return match ? match[1].trim() : fallback;
}

/**
 * Lists and parses all Architecture Decision Records (ADRs) in a directory.
 */
export function listAdrs(adrDir: string): AdrSummary[] {
  if (!fs.existsSync(adrDir)) {
    return [];
  }

  const entries = fs.readdirSync(adrDir, { withFileTypes: true });
  const adrs: AdrSummary[] = [];

  for (const entry of entries) {
    if (!entry.isFile()) {
      continue;
    }

    const match = entry.name.match(ADR_FILENAME_PATTERN);
    if (!match) {
      continue;
    }

    const fullPath = path.join(adrDir, entry.name);
    const content = fs.readFileSync(fullPath, "utf8");

    adrs.push({
      id: match[1],
      title: extractH1Title(content, entry.name),
      status: extractMetadataField(content, "Status"),
      date: extractMetadataField(content, "Data"),
      filename: entry.name,
    });
  }

  return adrs.sort((a, b) => a.id.localeCompare(b.id));
}

/**
 * Validates whether a repository follows the mandatory SDD and ADR structure.
 * Optionally verifies that a specific feature spec exists and has required sections.
 */
export function validateSddStructure(
  repoRoot: string,
  featureName?: string
): SddValidationResult {
  const errors: string[] = [];
  const missingRequiredFiles: string[] = [];

  for (const relativePath of REQUIRED_GOVERNANCE_FILES) {
    const fullPath = path.join(repoRoot, relativePath);
    if (!fs.existsSync(fullPath)) {
      missingRequiredFiles.push(relativePath);
      errors.push(`Missing required governance file: ${relativePath}`);
    }
  }

  const adrDir = path.join(repoRoot, "docs", "adr");
  const adrs = listAdrs(adrDir);
  if (adrs.length === 0) {
    errors.push("At least one ADR matching NNNN-<title>.md is required in docs/adr/.");
  }

  let featureSpecPath: string | undefined;
  let featureSpecValid: boolean | undefined;

  if (featureName && featureName.trim().length > 0) {
    const normalizedName = featureName.trim().replace(/\.md$/i, "");
    featureSpecPath = path.join("docs", "specs", `${normalizedName}.md`);
    const fullSpecPath = path.join(repoRoot, featureSpecPath);

    if (!fs.existsSync(fullSpecPath)) {
      featureSpecValid = false;
      errors.push(`Missing feature specification: ${featureSpecPath}`);
    } else {
      const specContent = fs.readFileSync(fullSpecPath, "utf8");
      const hasHeading = /^#\s+/m.test(specContent);
      const hasAcceptance = /Crit[eé]rios de Aceite|Acceptance Criteria/i.test(specContent);

      featureSpecValid = hasHeading && hasAcceptance;
      if (!featureSpecValid) {
        errors.push(
          `Feature spec ${featureSpecPath} must contain a top-level heading and an acceptance criteria section.`
        );
      }
    }
  }

  return {
    valid: errors.length === 0,
    repoRoot,
    missingRequiredFiles,
    adrCount: adrs.length,
    featureSpecPath,
    featureSpecValid,
    errors,
  };
}

/**
 * Checks whether a target file path violates sensitive-file security rules.
 */
export function checkSensitivePath(targetPath: string): SensitivePathResult {
  const normalized = targetPath.replace(/\\/g, "/").trim();
  if (!normalized) {
    return { allowed: true };
  }

  const base = path.posix.basename(normalized);

  if (SENSITIVE_BASENAMES.has(base)) {
    return {
      allowed: false,
      reason: `Access to sensitive file '${base}' is blocked by security policy.`,
    };
  }

  if (base.startsWith(".env.") && base !== ".env.example") {
    return {
      allowed: false,
      reason: `Access to environment file '${base}' is blocked by security policy.`,
    };
  }

  if (SENSITIVE_EXTENSIONS.some((ext) => base.toLowerCase().endsWith(ext))) {
    return {
      allowed: false,
      reason: `Access to private key/certificate '${base}' is blocked by security policy.`,
    };
  }

  if (normalized.includes("/secrets/") || normalized.startsWith("secrets/")) {
    return {
      allowed: false,
      reason: `Access to secrets directory path '${normalized}' is blocked by security policy.`,
    };
  }

  return { allowed: true };
}
