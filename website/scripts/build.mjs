import { execFileSync } from "node:child_process";
import fs from "node:fs";
import os from "node:os";
import path from "node:path";
import { fileURLToPath, pathToFileURL } from "node:url";
import { verifyWebsiteEntities } from "./verify-entities.mjs";

const rootDir = path.resolve(path.dirname(fileURLToPath(import.meta.url)), "..");
const distDir = path.join(rootDir, "dist");
const ssrDir = path.join(rootDir, ".ssr");
const cacheDir = path.join(rootDir, ".cache");
const SITE_URL = "https://coffee-bun.uplang.dev";
const UPTRANS_RELEASE_URL =
  process.env.UPTRANS_DOWNLOAD_URL ||
  "https://github.com/KennethanCeyer/uptrans/releases/download/v0.3.16/uptrans-linux-x86_64";

function isExecutable(filePath) {
  try {
    fs.accessSync(filePath, process.platform === "win32" ? fs.constants.F_OK : fs.constants.X_OK);
    return true;
  } catch {
    return false;
  }
}

async function resolveBundlerBinary() {
  const isWin = process.platform === "win32";
  const binName = isWin ? "uptrans.exe" : "uptrans";
  const candidates = [
    process.env.UPTRANS_BIN,
    path.join(os.homedir(), ".local", "bin", binName),
    isWin && process.env.LOCALAPPDATA ? path.join(process.env.LOCALAPPDATA, "up", "bin", binName) : null,
    path.join(cacheDir, binName),
    isWin ? null : "/usr/local/bin/uptrans",
  ].filter(Boolean);

  for (const c of candidates) {
    if (isExecutable(c)) return c;
  }

  for (const cmd of [binName]) {
    try {
      const found = execFileSync(isWin ? "where" : "which", [cmd], { encoding: "utf8" }).split(/\r?\n/)[0].trim();
      if (found && isExecutable(found)) return found;
    } catch {}
  }

  if (process.platform !== "linux" || process.arch !== "x64") {
    throw new Error(
      `uptrans binary not found on PATH. Set UPTRANS_BIN before building on ${process.platform}/${process.arch}.`
    );
  }

  fs.mkdirSync(cacheDir, { recursive: true });
  const target = path.join(cacheDir, "uptrans");
  console.log(`[build] downloading uptrans binary from ${UPTRANS_RELEASE_URL}`);
  const resp = await fetch(UPTRANS_RELEASE_URL, { redirect: "follow" });
  if (!resp.ok) {
    throw new Error(`Failed to download uptrans (${resp.status} ${resp.statusText})`);
  }
  const buf = Buffer.from(await resp.arrayBuffer());
  fs.writeFileSync(target, buf, { mode: 0o755 });
  fs.chmodSync(target, 0o755);
  return target;
}

function escapeAttr(str) {
  return String(str)
    .replaceAll("&", "&amp;")
    .replaceAll('"', "&quot;")
    .replaceAll("<", "&lt;")
    .replaceAll(">", "&gt;");
}

const SECTION_LABELS = {
  docs: "Docs",
  reference: "Reference",
  install: "Install",
  downloads: "Downloads",
  benchmarks: "Benchmarks",
  playground: "Playground",
};

function cleanBreadcrumbTitle(title) {
  return String(title || "")
    .replace(/\s*[—|\-]\s*(up|upx|uptrans|uplift|upkit|upterm|upcom|upped|termrec|coffee-bun).*$/i, "")
    .trim();
}

function buildBreadcrumbs(route, title, routeSet) {
  if (!route || route === "/") return null;
  const segs = route.replace(/^\/+/, "").split("/").filter(Boolean);
  if (segs.length === 0) return null;

  const items = [{ "@type": "ListItem", position: 1, name: "Home", item: `${SITE_URL}/` }];
  const section = segs[0];
  const sectionPath = `/${section}`;
  const sectionName = SECTION_LABELS[section] || section.charAt(0).toUpperCase() + section.slice(1);

  if (segs.length === 1) {
    items.push({
      "@type": "ListItem",
      position: 2,
      name: sectionName,
      item: `${SITE_URL}${route}`,
    });
  } else {
    if (routeSet && routeSet.has(sectionPath)) {
      items.push({
        "@type": "ListItem",
        position: 2,
        name: sectionName,
        item: `${SITE_URL}${sectionPath}`,
      });
      items.push({
        "@type": "ListItem",
        position: 3,
        name: cleanBreadcrumbTitle(title) || segs[segs.length - 1],
        item: `${SITE_URL}${route}`,
      });
    } else {
      items.push({
        "@type": "ListItem",
        position: 2,
        name: cleanBreadcrumbTitle(title) || segs[segs.length - 1],
        item: `${SITE_URL}${route}`,
      });
    }
  }

  return {
    "@context": "https://schema.org",
    "@type": "BreadcrumbList",
    itemListElement: items,
  };
}

function injectSeo(templateHtml, route, ssrHtml, meta, routeSet) {
  const canonical = `${SITE_URL}${route === "/" ? "/" : route}`;
  const authorObj = {
    "@type": "Person",
    name: "Sungmin Han",
    url: "https://www.sungmin.me",
  };
  const jsonLdList = [];
  const breadcrumb = buildBreadcrumbs(route, meta.title, routeSet);
  if (breadcrumb) jsonLdList.push(breadcrumb);

  if (route === "/") {
    const navOrder = ["docs", "reference", "install", "downloads", "benchmarks", "playground"];
    const navItems = navOrder
      .filter((sec) => routeSet && routeSet.has(`/${sec}`))
      .map((sec) => ({
        "@context": "https://schema.org",
        "@type": "SiteNavigationElement",
        name: SECTION_LABELS[sec],
        url: `${SITE_URL}/${sec}`,
      }));
    jsonLdList.push(
      {
        "@context": "https://schema.org",
        "@type": "WebSite",
        name: meta.title,
        description: meta.description,
        url: SITE_URL,
        inLanguage: "en",
        author: authorObj,
      },
      {
        "@context": "https://schema.org",
        "@type": "SoftwareApplication",
        name: meta.title,
        description: meta.description,
        url: canonical,
        applicationCategory: "DeveloperApplication",
        operatingSystem: "macOS, Linux, WSL, Windows",
        license: "https://opensource.org/licenses/MIT",
        codeRepository: "https://github.com/KennethanCeyer/coffee-bun",
        author: authorObj,
      },
      ...navItems
    );
  } else if (route.startsWith("/docs") || route.startsWith("/reference")) {
    jsonLdList.push({
      "@context": "https://schema.org",
      "@type": "TechArticle",
      headline: meta.title,
      description: meta.description,
      url: canonical,
      mainEntityOfPage: { "@type": "WebPage", "@id": canonical },
      inLanguage: "en",
      author: authorObj,
      isPartOf: { "@type": "WebSite", url: SITE_URL },
    });
  } else {
    jsonLdList.push({
      "@context": "https://schema.org",
      "@type": "WebPage",
      name: meta.title,
      description: meta.description,
      url: canonical,
      inLanguage: "en",
      isPartOf: { "@type": "WebSite", url: SITE_URL },
    });
  }

  const jsonLd = JSON.stringify(jsonLdList.length === 1 ? jsonLdList[0] : jsonLdList);

  let html = templateHtml;
  html = html.replace(/<title>[^<]*<\/title>/, `<title>${escapeAttr(meta.title)}</title>`);
  html = html.replace(
    /<meta name="description" content="[^"]*"\s*\/>/,
    `<meta name="description" content="${escapeAttr(meta.description)}" />`
  );
  html = html.replace(
    /<link rel="canonical" href="[^"]*"\s*\/>/,
    `<link rel="canonical" href="${escapeAttr(canonical)}" />`
  );
  html = html.replace(
    /<meta property="og:title" content="[^"]*"\s*\/>/,
    `<meta property="og:title" content="${escapeAttr(meta.title)}" />`
  );
  html = html.replace(
    /<meta property="og:description" content="[^"]*"\s*\/>/,
    `<meta property="og:description" content="${escapeAttr(meta.description)}" />`
  );
  html = html.replace(
    /<meta property="og:url" content="[^"]*"\s*\/>/,
    `<meta property="og:url" content="${escapeAttr(canonical)}" />`
  );
  html = html.replace(
    /<meta name="twitter:title" content="[^"]*"\s*\/>/,
    `<meta name="twitter:title" content="${escapeAttr(meta.title)}" />`
  );
  html = html.replace(
    /<meta name="twitter:description" content="[^"]*"\s*\/>/,
    `<meta name="twitter:description" content="${escapeAttr(meta.description)}" />`
  );
  html = html.replace(
    "<!--SEO_EXTRA-->",
    `<script type="application/ld+json">${jsonLd}</script>`
  );
  html = html.replace("<!--SSR_OUTLET-->", ssrHtml);
  return html;
}

async function main() {
  const bundlerBin = await resolveBundlerBinary();
  fs.rmSync(distDir, { recursive: true, force: true });
  fs.rmSync(ssrDir, { recursive: true, force: true });

  console.log(`[build] bundling client app with ${bundlerBin}`);
  execFileSync(
    bundlerBin,
    [
      "web",
      "bundle",
      "src/main.upx",
      "-o",
      "dist",
      "--minify",
      "--sourcemap",
      "--html",
      "index.html",
      "--public-dir",
      "public",
    ],
    { cwd: rootDir, stdio: "inherit" }
  );

  console.log("[build] emitting SSR modules via emit-js");
  execFileSync(bundlerBin, ["emit-js", "src", "-o", ".ssr"], {
    cwd: rootDir,
    stdio: "inherit",
  });

  const ssrMod = await import(pathToFileURL(path.join(ssrDir, "ssr.js")).href);
  const routes = ssrMod.getPrerenderRoutes();
  const routeSet = new Set(routes.map((r) => r.path));
  const baseHtml = fs.readFileSync(path.join(distDir, "index.html"), "utf8");

  for (const r of routes) {
    const rendered = ssrMod.renderRoute(r.path);
    const fullHtml = injectSeo(baseHtml, r.path, rendered, r, routeSet);
    const outFile =
      r.path === "/"
        ? path.join(distDir, "index.html")
        : path.join(distDir, r.path.replace(/^\/+/, ""), "index.html");
    fs.mkdirSync(path.dirname(outFile), { recursive: true });
    fs.writeFileSync(outFile, fullHtml, "utf8");
  }

  const today = new Date().toISOString().slice(0, 10);
  const sitemapUrls = routes
    .map((r) => {
      const loc = `${SITE_URL}${r.path === "/" ? "/" : r.path}`;
      const prio = r.path === "/" ? "1.0" : r.path.startsWith("/docs") ? "0.8" : "0.9";
      return `  <url>\n    <loc>${loc}</loc>\n    <lastmod>${today}</lastmod>\n    <priority>${prio}</priority>\n  </url>`;
    })
    .join("\n");
  const sitemap = `<?xml version="1.0" encoding="UTF-8"?>\n<urlset xmlns="http://www.sitemaps.org/schemas/sitemap/0.9">\n${sitemapUrls}\n</urlset>\n`;
  fs.writeFileSync(path.join(distDir, "sitemap.xml"), sitemap, "utf8");

  console.log(`[build] pre-rendered ${routes.length} SSR/SEO route(s) + sitemap.xml into dist/`);

  const audit = verifyWebsiteEntities({ rootDir, distDir, ssrDir });
  if (!audit.ok) {
    console.error(`[build] HTML entity verification FAILED (${audit.errors.length} issue(s)):`);
    for (const err of audit.errors) {
      console.error(`  - ${err}`);
    }
    process.exit(1);
  }
  console.log(
    `[build] entity audit OK: ${audit.stats.upxFiles} .upx, ${audit.stats.ssrFiles} .ssr js, ${audit.stats.jsFiles} bundle js, ${audit.stats.htmlFiles} html file(s) — zero literal or double-escaped HTML entities.`
  );
}

main().catch((err) => {
  console.error("[build] fatal:", err);
  process.exit(1);
});
