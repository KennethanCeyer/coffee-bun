import fs from "node:fs";
import path from "node:path";
import { fileURLToPath } from "node:url";

const ANY_ENTITY_RE = /&(#x[0-9a-fA-F]+|#\d+|[a-zA-Z][a-zA-Z0-9]+);/g;
const DOUBLE_ESCAPED_RE = /&amp;(#x[0-9a-fA-F]+|#\d+|[a-zA-Z][a-zA-Z0-9]+);/g;
const ALLOWED_HTML_SYNTAX_ENTITIES = new Set([
  "&amp;",
  "&lt;",
  "&gt;",
  "&quot;",
  "&#x27;",
  "&#39;",
  "&apos;",
]);

function walkFiles(dir) {
  if (!fs.existsSync(dir)) return [];
  const results = [];
  for (const entry of fs.readdirSync(dir, { withFileTypes: true })) {
    const full = path.join(dir, entry.name);
    if (entry.isDirectory()) {
      results.push(...walkFiles(full));
    } else {
      results.push(full);
    }
  }
  return results.sort();
}

function isLegitimateJsEscapeHelper(text, matchIndex, entity) {
  // Only allow the 5 HTML syntax escape literals when clearly inside an HTML escaper
  // such as `if (ch === "&") out += "&amp;"` or `.replace(/&/g, "&amp;")`.
  if (!ALLOWED_HTML_SYNTAX_ENTITIES.has(entity)) return false;
  const ctxStart = Math.max(0, matchIndex - 60);
  const ctxEnd = Math.min(text.length, matchIndex + entity.length + 40);
  const ctx = text.slice(ctxStart, ctxEnd);
  return (
    /(?:ch|c|char|str|s)\s*===\s*["'][&<>"']["']/.test(ctx) ||
    /\.replace(?:All)?\s*\([^)]*["'\/][&<>"']/.test(ctx) ||
    /escape(?:Html|Attr|Xml)/i.test(ctx) ||
    /["'][&<>"']["']\s*:\s*["']&/.test(ctx)
  );
}

function lineNumberAt(text, index) {
  let line = 1;
  for (let i = 0; i < index; i += 1) {
    if (text.charCodeAt(i) === 10) line += 1;
  }
  return line;
}

export function verifyWebsiteEntities(options = {}) {
  const rootDir =
    options.rootDir ||
    path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
  const srcDir = options.srcDir || path.join(rootDir, "src");
  const distDir = options.distDir || path.join(rootDir, "dist");
  const ssrDir = options.ssrDir || path.join(rootDir, ".ssr");

  const errors = [];
  const stats = {
    upxFiles: 0,
    ssrFiles: 0,
    jsFiles: 0,
    htmlFiles: 0,
  };

  // 1. Audit website/src/**/*.upx for zero literal HTML entities
  const upxFiles = walkFiles(srcDir).filter((f) => f.endsWith(".upx"));
  stats.upxFiles = upxFiles.length;
  for (const filePath of upxFiles) {
    const rel = path.relative(rootDir, filePath);
    const content = fs.readFileSync(filePath, "utf8");
    for (const match of content.matchAll(ANY_ENTITY_RE)) {
      const line = lineNumberAt(content, match.index);
      errors.push(
        `[upx] ${rel}:${line} contains literal HTML entity "${match[0]}" (use UTF-8 characters or raw JSX text)`
      );
    }
  }

  // 2. Audit emitted .ssr/**/*.js (if present) for zero literal HTML entities
  const ssrFiles = walkFiles(ssrDir).filter(
    (f) => f.endsWith(".js") || f.endsWith(".mjs")
  );
  stats.ssrFiles = ssrFiles.length;
  for (const filePath of ssrFiles) {
    const rel = path.relative(rootDir, filePath);
    const content = fs.readFileSync(filePath, "utf8");
    for (const match of content.matchAll(ANY_ENTITY_RE)) {
      if (isLegitimateJsEscapeHelper(content, match.index, match[0])) continue;
      const line = lineNumberAt(content, match.index);
      errors.push(
        `[ssr] ${rel}:${line} contains unescaped/literal HTML entity "${match[0]}"`
      );
    }
  }

  // 3. Audit built JS bundles in dist/
  if (!fs.existsSync(distDir)) {
    errors.push(`[dist] build output directory missing: ${distDir}`);
  } else {
    const jsFiles = walkFiles(distDir).filter(
      (f) => f.endsWith(".js") || f.endsWith(".mjs")
    );
    stats.jsFiles = jsFiles.length;
    for (const filePath of jsFiles) {
      const rel = path.relative(rootDir, filePath);
      const content = fs.readFileSync(filePath, "utf8");
      for (const match of content.matchAll(ANY_ENTITY_RE)) {
        if (isLegitimateJsEscapeHelper(content, match.index, match[0])) {
          continue;
        }
        const start = Math.max(0, match.index - 24);
        const end = Math.min(content.length, match.index + match[0].length + 24);
        const snippet = JSON.stringify(content.slice(start, end));
        errors.push(
          `[bundle] ${rel} contains literal HTML entity "${match[0]}" in ${snippet}`
        );
      }
    }

    // 4. Audit built HTML files in dist/
    const htmlFiles = walkFiles(distDir).filter((f) => f.endsWith(".html"));
    stats.htmlFiles = htmlFiles.length;
    if (htmlFiles.length === 0) {
      errors.push(`[html] no pre-rendered HTML files found in ${distDir}`);
    }

    for (const filePath of htmlFiles) {
      const rel = path.relative(rootDir, filePath);
      const content = fs.readFileSync(filePath, "utf8");

      // 4a. Check double-escaped entities
      for (const match of content.matchAll(DOUBLE_ESCAPED_RE)) {
        const line = lineNumberAt(content, match.index);
        errors.push(
          `[html] ${rel}:${line} contains double-escaped HTML entity "${match[0]}"`
        );
      }

      // 4b. Check for disallowed named/numeric entities outside standard HTML escaping
      for (const match of content.matchAll(ANY_ENTITY_RE)) {
        if (!ALLOWED_HTML_SYNTAX_ENTITIES.has(match[0])) {
          const line = lineNumberAt(content, match.index);
          errors.push(
            `[html] ${rel}:${line} contains non-syntax HTML entity "${match[0]}" (prefer UTF-8 character)`
          );
        }
      }

      // 4c. Validate JSON-LD scripts contain valid JSON and zero HTML entities
      for (const match of content.matchAll(
        /<script type="application\/ld\+json">([\s\S]*?)<\/script>/g
      )) {
        const rawJson = match[1];
        const ent = rawJson.match(ANY_ENTITY_RE);
        if (ent) {
          errors.push(
            `[json-ld] ${rel} contains HTML entity in JSON-LD payload: ${ent.join(", ")}`
          );
        }
        try {
          JSON.parse(rawJson);
        } catch (err) {
          errors.push(`[json-ld] ${rel} has invalid JSON-LD: ${err.message}`);
        }
      }

      // 4d. Check unreplaced SSR/SEO placeholders and empty root
      if (content.includes("<!--SSR_OUTLET-->")) {
        errors.push(`[ssr] ${rel} still contains unreplaced <!--SSR_OUTLET-->`);
      }
      if (content.includes("<!--SEO_EXTRA-->")) {
        errors.push(`[seo] ${rel} still contains unreplaced <!--SEO_EXTRA-->`);
      }
      const rootMatch = content.match(/<div id="root">([\s\S]*?)<\/div>/);
      if (!rootMatch || rootMatch[1].trim().length === 0) {
        errors.push(`[ssr] ${rel} has an empty #root container`);
      }
    }
  }

  return { ok: errors.length === 0, errors, stats };
}

const isMain =
  process.argv[1] &&
  path.resolve(process.argv[1]) ===
    path.resolve(fileURLToPath(import.meta.url));

if (isMain) {
  const result = verifyWebsiteEntities();
  if (!result.ok) {
    console.error(
      `[verify-entities] FAILED with ${result.errors.length} issue(s):`
    );
    for (const err of result.errors) {
      console.error(`  - ${err}`);
    }
    process.exit(1);
  }
  console.log(
    `[verify-entities] OK: audited ${result.stats.upxFiles} .upx, ${result.stats.ssrFiles} .ssr js, ${result.stats.jsFiles} bundle js, ${result.stats.htmlFiles} html file(s) — zero literal or double-escaped HTML entities.`
  );
}
