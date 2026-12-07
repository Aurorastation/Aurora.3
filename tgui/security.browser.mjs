// Run without building (Node 23.5+ and Edge/Chromium): node --test tgui/security.browser.mjs
// Kept outside Bun's *.test.* discovery because this harness requires Node and a real browser.
// Set SECURITY_TEST_BROWSER to use another Chromium executable.
import nodeAssert from 'node:assert/strict';
import { spawnSync } from 'node:child_process';
import { mkdtempSync, readFileSync, rmSync, writeFileSync } from 'node:fs';
import { stripTypeScriptTypes } from 'node:module';
import { tmpdir } from 'node:os';
import { dirname, join, resolve, sep } from 'node:path';
import { test } from 'node:test';
import { fileURLToPath, pathToFileURL } from 'node:url';

// DOMPurify must be checked in a browser: emulated DOMs have different parsing
// and traversal behavior, especially when forbidden elements are unwrapped.
const root = dirname(fileURLToPath(import.meta.url));
const results = [];

const payloads = [
  '<script>alert(1)</script><b>Text</b>',
  '<img src=x onerror=alert(1)>Text',
  '<svg onload=alert(1)><a href="javascript:alert(1)">Text</a></svg>',
  '<math><mtext><img src=x onerror=alert(1)></mtext></math>',
  '<a href="javascript:alert(1)">Text</a>',
  '<a href="java&#x09;script:alert(1)">Text</a>',
  '<iframe srcdoc="<script>alert(1)</script>"></iframe>Text',
  '<form><button formaction="javascript:alert(1)">Text</button></form>',
];

function runBrowserTests(payloads, sanitizeText, sanitizeChatHtml) {
  const assert = {
    ok(value, message) {
      if (!value) throw new Error(message || 'Assertion failed');
    },
    equal(actual, expected) {
      if (actual !== expected)
        throw new Error(JSON.stringify({ actual, expected }));
    },
    match(value, pattern) {
      if (!pattern.test(value)) throw new Error(value);
    },
  };
  const results = [];
  function check(name, run) {
    try {
      run();
      results.push({ name, passed: true });
    } catch (error) {
      results.push({ name, passed: false, error: String(error) });
    }
  }
  for (const [name, sanitize] of [
    ['UI', sanitizeText],
    [
      'flavor links',
      (html) =>
        sanitizeText(html, false, ['a', 'b', 'i', 'u', 'br', 'p', 'span']),
    ],
    ['chat', sanitizeChatHtml],
  ]) {
    for (const payload of payloads) {
      check(`${name} rejects executable markup: ${payload}`, () => {
        const document = new window.DOMParser().parseFromString(
          sanitize(payload),
          'text/html',
        );
        assert.equal(
          document.querySelector(
            'script, iframe, svg, math, object, embed, form',
          ),
          null,
        );
        for (const element of document.querySelectorAll('*')) {
          for (const attribute of element.attributes) {
            assert.ok(!/^on/i.test(attribute.name), attribute.name);
            if (/^(href|src|action|formaction)$/i.test(attribute.name)) {
              assert.ok(
                !/^\s*(javascript|vbscript|data):/i.test(attribute.value),
                attribute.value,
              );
            }
          }
        }
      });
    }
  }

  check('UI keeps paper formatting and report field markers', () => {
    const html =
      '<table><tr><td><b>Report</b><span data-report-field="1">Value</span></td></tr></table>';
    const document = new window.DOMParser().parseFromString(
      sanitizeText(html),
      'text/html',
    );
    assert.equal(document.querySelector('td b')?.textContent, 'Report');
    assert.equal(
      document.querySelector('[data-report-field="1"]')?.textContent,
      'Value',
    );
  });

  check(
    'chat keeps game links, external links, icons and tooltip metadata',
    () => {
      const html =
        '<a href="byond://?src=test;action=read">Read</a><a href="https://example.com">Link</a><img src="icon.png"><span class="warning" style="color: red" data-component="Tooltip" data-content="Info">Text</span>';
      const document = new window.DOMParser().parseFromString(
        sanitizeChatHtml(html),
        'text/html',
      );
      assert.equal(
        document.querySelector('a')?.getAttribute('href'),
        'byond://?src=test;action=read',
      );
      assert.equal(
        document.querySelectorAll('a')[1]?.getAttribute('href'),
        'https://example.com',
      );
      assert.equal(
        document.querySelector('img')?.getAttribute('src'),
        'icon.png',
      );
      assert.equal(
        document
          .querySelector('[data-component="Tooltip"]')
          ?.getAttribute('data-content'),
        'Info',
      );
      assert.equal(document.querySelector('span')?.className, 'warning');
      assert.match(
        document.querySelector('span')?.getAttribute('style') || '',
        /color/,
      );
    },
  );

  check('chat strips stylesheet injection', () => {
    assert.ok(
      !sanitizeChatHtml('<style>body{display:none}</style>Text').includes(
        '<style',
      ),
    );
  });

  return results;
}

const payloadSource = JSON.stringify(payloads).replaceAll('<', '\\u003c');
function loadFunction(path) {
  return stripTypeScriptTypes(readFileSync(join(root, path), 'utf8'))
    .replace(/^import DOMPurify from 'dompurify';\s*/m, '')
    .replace('export function ', 'function ');
}

const directory = mkdtempSync(join(tmpdir(), 'aurora-html-security-'));
try {
  const purifier = readFileSync(
    join(root, 'node_modules/dompurify/dist/purify.min.js'),
    'utf8',
  );
  const html =
    '<!doctype html><meta charset="utf-8"><pre id="results"></pre><script>' +
    purifier +
    '</script><script>' +
    loadFunction('packages/tgui/sanitize.ts') +
    loadFunction('packages/tgui-panel/chat/sanitize.ts') +
    'document.getElementById("results").textContent = JSON.stringify((' +
    runBrowserTests.toString() +
    ')(' +
    payloadSource +
    ', sanitizeText, sanitizeChatHtml));' +
    '</script>';
  const page = join(directory, 'test.html');
  writeFileSync(page, html);
  const edge =
    process.env.SECURITY_TEST_BROWSER ||
    'C:/Program Files (x86)/Microsoft/Edge/Application/msedge.exe';
  const browser = spawnSync(
    edge,
    [
      '--headless',
      '--disable-gpu',
      '--no-first-run',
      '--no-default-browser-check',
      '--user-data-dir=' + join(directory, 'profile'),
      '--dump-dom',
      pathToFileURL(page).href,
    ],
    { encoding: 'utf8', windowsHide: true, timeout: 30000 },
  );
  nodeAssert.ifError(browser.error);
  nodeAssert.equal(browser.status, 0, browser.stderr);
  const output = browser.stdout.match(/<pre id="results">(.*?)<\/pre>/s)?.[1];
  nodeAssert.ok(output, browser.stdout + browser.stderr);
  results.push(
    ...JSON.parse(
      output
        .replaceAll('&lt;', '<')
        .replaceAll('&gt;', '>')
        .replaceAll('&amp;', '&'),
    ),
  );
  nodeAssert.equal(results.length, 27);
} finally {
  // Only remove the unique directory created by this invocation.
  const target = resolve(directory);
  nodeAssert.ok(
    target.startsWith(resolve(tmpdir()) + sep) &&
      target.includes('aurora-html-security-'),
  );
  rmSync(target, { recursive: true, force: true, maxRetries: 3 });
}
for (const result of results) {
  test(result.name, () => nodeAssert.equal(result.passed, true, result.error));
}
