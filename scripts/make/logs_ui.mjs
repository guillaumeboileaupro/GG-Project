#!/usr/bin/env node

import fs from 'node:fs';
import http from 'node:http';
import path from 'node:path';
import { URL } from 'node:url';

const logFileArg = process.argv[2];
const hostArg = process.argv[3];
const portArg = process.argv[4];

const logFile = logFileArg || process.env.MAKE_LOG_FILE || path.join('.make-logs', 'history.jsonl');
const host = hostArg || process.env.MAKE_LOG_UI_HOST || '127.0.0.1';
const port = Number(portArg || process.env.MAKE_LOG_UI_PORT || 8787);

if (!Number.isInteger(port) || port < 1 || port > 65535) {
  console.error(`Invalid port: ${portArg ?? process.env.MAKE_LOG_UI_PORT ?? 'undefined'}`);
  process.exit(1);
}

function readLogs(limit) {
  if (!fs.existsSync(logFile)) {
    return [];
  }

  const text = fs.readFileSync(logFile, 'utf8');
  const lines = text.split(/\r?\n/).filter(Boolean);
  const entries = [];

  for (let i = lines.length - 1; i >= 0; i -= 1) {
    try {
      entries.push(JSON.parse(lines[i]));
    } catch {
      // Ignore malformed lines so the UI still works.
    }
    if (entries.length >= limit) {
      break;
    }
  }

  return entries;
}

const page = `<!doctype html>
<html lang="en">
<head>
  <meta charset="utf-8">
  <meta name="viewport" content="width=device-width, initial-scale=1">
  <title>Make Logs</title>
  <style>
    :root {
      --bg: #f6f6f1;
      --surface: #ffffff;
      --text: #1e293b;
      --muted: #64748b;
      --border: #d1d5db;
      --accent: #0f766e;
      --danger: #be123c;
      --mono: "JetBrains Mono", "Fira Code", Consolas, monospace;
      --sans: "IBM Plex Sans", "Segoe UI", system-ui, sans-serif;
    }
    * {
      box-sizing: border-box;
    }
    body {
      margin: 0;
      background: radial-gradient(circle at top left, #fef3c7 0%, #f6f6f1 35%, #e2e8f0 100%);
      color: var(--text);
      font-family: var(--sans);
      min-height: 100vh;
    }
    .layout {
      max-width: 1200px;
      margin: 1.5rem auto;
      padding: 0 1rem 1.5rem;
    }
    .panel {
      background: var(--surface);
      border: 1px solid var(--border);
      border-radius: 14px;
      box-shadow: 0 10px 30px rgba(15, 23, 42, 0.08);
    }
    .head {
      padding: 1rem;
      border-bottom: 1px solid var(--border);
    }
    .title {
      margin: 0;
      font-size: 1.2rem;
    }
    .subtitle {
      margin: 0.3rem 0 0;
      color: var(--muted);
      font-size: 0.9rem;
      font-family: var(--mono);
      word-break: break-all;
    }
    .toolbar {
      display: grid;
      gap: 0.6rem;
      grid-template-columns: repeat(auto-fit, minmax(180px, 1fr));
      padding: 1rem;
      border-bottom: 1px solid var(--border);
    }
    .toolbar input,
    .toolbar select,
    .toolbar button {
      border: 1px solid var(--border);
      border-radius: 9px;
      padding: 0.55rem 0.65rem;
      font: inherit;
      background: #fff;
      color: var(--text);
    }
    .toolbar button {
      background: var(--accent);
      color: #fff;
      cursor: pointer;
      border-color: #0f766e;
    }
    .toolbar button:hover {
      filter: brightness(0.95);
    }
    .stats {
      display: flex;
      flex-wrap: wrap;
      gap: 0.5rem;
      padding: 0 1rem 1rem;
    }
    .badge {
      border: 1px solid var(--border);
      border-radius: 999px;
      padding: 0.3rem 0.6rem;
      font-size: 0.8rem;
      background: #fff;
    }
    .table-wrap {
      overflow-x: auto;
      padding: 0 1rem 1rem;
    }
    table {
      width: 100%;
      border-collapse: collapse;
      min-width: 980px;
      table-layout: fixed;
    }
    th, td {
      text-align: left;
      border-bottom: 1px solid var(--border);
      padding: 0.5rem;
      vertical-align: top;
      font-size: 0.84rem;
    }
    th {
      color: var(--muted);
      font-weight: 600;
      font-size: 0.78rem;
      text-transform: uppercase;
      letter-spacing: 0.04em;
    }
    td.status-success {
      color: var(--accent);
      font-weight: 700;
    }
    td.status-failure {
      color: var(--danger);
      font-weight: 700;
    }
    td code {
      font-family: var(--mono);
      font-size: 0.78rem;
      white-space: pre-wrap;
      word-break: break-word;
      display: inline-block;
    }
    .empty {
      color: var(--muted);
      padding: 1rem;
      text-align: center;
    }
  </style>
</head>
<body>
  <div class="layout">
    <div class="panel">
      <div class="head">
        <h1 class="title">Make Command Logs</h1>
        <p class="subtitle" id="logPath"></p>
      </div>
      <div class="toolbar">
        <input id="search" placeholder="Search target / command / user">
        <select id="statusFilter">
          <option value="">All status</option>
          <option value="success">success</option>
          <option value="failure">failure</option>
        </select>
        <select id="targetFilter">
          <option value="">All targets</option>
        </select>
        <button id="refreshBtn" type="button">Refresh now</button>
      </div>
      <div class="stats">
        <span class="badge" id="countBadge">Rows: 0</span>
        <span class="badge" id="okBadge">Success: 0</span>
        <span class="badge" id="koBadge">Failure: 0</span>
        <span class="badge" id="updatedBadge">Updated: never</span>
      </div>
      <div class="table-wrap">
        <table>
          <thead>
            <tr>
              <th>Started</th>
              <th>Target</th>
              <th>Status</th>
              <th>Code</th>
              <th>Duration(s)</th>
              <th>User</th>
              <th>Requested</th>
              <th>Command</th>
            </tr>
          </thead>
          <tbody id="rows"></tbody>
        </table>
        <div class="empty" id="emptyState" hidden>No log entries match the current filters.</div>
      </div>
    </div>
  </div>
  <script>
    const state = { logs: [] };
    const searchEl = document.getElementById('search');
    const statusEl = document.getElementById('statusFilter');
    const targetEl = document.getElementById('targetFilter');
    const refreshBtn = document.getElementById('refreshBtn');
    const rowsEl = document.getElementById('rows');
    const emptyEl = document.getElementById('emptyState');
    const logPathEl = document.getElementById('logPath');
    const countBadge = document.getElementById('countBadge');
    const okBadge = document.getElementById('okBadge');
    const koBadge = document.getElementById('koBadge');
    const updatedBadge = document.getElementById('updatedBadge');

    function esc(value) {
      return String(value ?? '')
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#039;');
    }

    function renderTargets() {
      const current = targetEl.value;
      const targets = [...new Set(state.logs.map((entry) => entry.target).filter(Boolean))].sort();

      targetEl.innerHTML = '<option value="">All targets</option>' + targets
        .map((target) => '<option value="' + esc(target) + '">' + esc(target) + '</option>')
        .join('');

      if (targets.includes(current)) {
        targetEl.value = current;
      }
    }

    function applyFilters() {
      const query = searchEl.value.trim().toLowerCase();
      const status = statusEl.value;
      const target = targetEl.value;

      return state.logs.filter((entry) => {
        if (status && entry.status !== status) {
          return false;
        }
        if (target && entry.target !== target) {
          return false;
        }

        if (!query) {
          return true;
        }

        const haystack = [
          entry.target,
          entry.requestedGoals,
          entry.status,
          entry.user,
          entry.host,
          entry.cwd,
          entry.command
        ]
          .map((value) => String(value ?? '').toLowerCase())
          .join(' ');

        return haystack.includes(query);
      });
    }

    function renderRows() {
      const rows = applyFilters();
      const successCount = rows.filter((entry) => entry.status === 'success').length;
      const failureCount = rows.filter((entry) => entry.status === 'failure').length;

      countBadge.textContent = 'Rows: ' + rows.length;
      okBadge.textContent = 'Success: ' + successCount;
      koBadge.textContent = 'Failure: ' + failureCount;

      if (rows.length === 0) {
        rowsEl.innerHTML = '';
        emptyEl.hidden = false;
        return;
      }

      emptyEl.hidden = true;
      rowsEl.innerHTML = rows.map((entry) => {
        const statusClass = entry.status === 'success' ? 'status-success' : 'status-failure';
        return '<tr>'
          + '<td><code>' + esc(entry.startedAt || '') + '</code></td>'
          + '<td><code>' + esc(entry.target || '') + '</code></td>'
          + '<td class="' + statusClass + '">' + esc(entry.status || '') + '</td>'
          + '<td><code>' + esc(entry.exitCode ?? '') + '</code></td>'
          + '<td><code>' + esc(entry.durationSec ?? '') + '</code></td>'
          + '<td><code>' + esc(entry.user || '') + '@' + esc(entry.host || '') + '</code></td>'
          + '<td><code>' + esc(entry.requestedGoals || '') + '</code></td>'
          + '<td><code>' + esc(entry.command || '') + '</code></td>'
          + '</tr>';
      }).join('');
    }

    async function loadLogs() {
      const response = await fetch('/api/logs?limit=2500', { cache: 'no-store' });
      if (!response.ok) {
        throw new Error('HTTP ' + response.status);
      }
      const payload = await response.json();
      state.logs = payload.logs || [];
      logPathEl.textContent = payload.logFile || '';
      updatedBadge.textContent = 'Updated: ' + new Date().toLocaleTimeString();
      renderTargets();
      renderRows();
    }

    async function refresh() {
      try {
        await loadLogs();
      } catch (error) {
        updatedBadge.textContent = 'Updated: error';
        console.error(error);
      }
    }

    [searchEl, statusEl, targetEl].forEach((el) => el.addEventListener('input', renderRows));
    refreshBtn.addEventListener('click', refresh);

    refresh();
    setInterval(refresh, 5000);
  </script>
</body>
</html>
`;

function sendJson(res, statusCode, payload) {
  res.writeHead(statusCode, {
    'Content-Type': 'application/json; charset=utf-8',
    'Cache-Control': 'no-store',
  });
  res.end(JSON.stringify(payload));
}

const server = http.createServer((req, res) => {
  const parsed = new URL(req.url || '/', `http://${host}:${port}`);
  const pathname = parsed.pathname;

  if (pathname === '/api/logs') {
    const requestedLimit = Number(parsed.searchParams.get('limit') || '2500');
    const limit = Number.isInteger(requestedLimit) && requestedLimit > 0 ? Math.min(requestedLimit, 10000) : 2500;
    sendJson(res, 200, { logs: readLogs(limit), logFile });
    return;
  }

  if (pathname === '/health') {
    res.writeHead(200, { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' });
    res.end('ok');
    return;
  }

  if (pathname === '/' || pathname === '/index.html') {
    res.writeHead(200, { 'Content-Type': 'text/html; charset=utf-8', 'Cache-Control': 'no-store' });
    res.end(page);
    return;
  }

  res.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8', 'Cache-Control': 'no-store' });
  res.end('Not found');
});

server.listen(port, host, () => {
  console.log(`Make logs UI available at http://${host}:${port}`);
  console.log(`Reading logs from: ${logFile}`);
});
