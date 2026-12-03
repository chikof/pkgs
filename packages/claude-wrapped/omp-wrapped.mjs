#!/usr/bin/env node
// Converts omp sessions to Claude Code transcript shape in a temp CLAUDE_CONFIG_DIR, then runs the unpatched wrapped.mjs on it.
// Any real ~/.claude/projects history is copied in too (wrapped.mjs skips symlinked dirs). Usage: omp-wrapped.mjs [wrapped.mjs args]
import fs from 'node:fs';
import os from 'node:os';
import path from 'node:path';
import { spawnSync } from 'node:child_process';
import { fileURLToPath } from 'node:url';

const args = process.argv.slice(2);
const yi = args.indexOf('--year');
const year = yi >= 0 ? Number(args[yi + 1]) : new Date().getFullYear();
const since = new Date(year, 0, 1).getTime();
const ompDir = path.join(process.env.PI_CODING_AGENT_DIR || path.join(os.homedir(), '.omp', 'agent'), 'sessions');
const claudeDir = process.env.CLAUDE_CONFIG_DIR || path.join(os.homedir(), '.claude');

const TOOLS = { read: 'Read', edit: 'Edit', write: 'Write', bash: 'Bash', grep: 'Grep', glob: 'Glob', task: 'Task', web_search: 'WebSearch', todo: 'TodoWrite' };
const stripSel = p => p.replace(/:(?:raw:)?[\d,+\-]*(?::raw)?$/, '');

function toolUse(b) {
  const a = b.arguments || {};
  const name = TOOLS[b.name] || b.name;
  if (b.name === 'read' && typeof a.path === 'string' && a.path.startsWith('skill://')) {
    return { type: 'tool_use', name: 'Skill', input: { skill: a.path.slice(8).split('/')[0] } };
  }
  const input = { ...a };
  if (typeof a.path === 'string') input.file_path = stripSel(a.path);
  if (b.name === 'edit' && typeof a.input === 'string') input.file_path = (a.input.match(/^\[([^\]#]+)#/m) || [])[1];
  return { type: 'tool_use', name, input };
}

function convert(file, out) {
  const lines = [];
  let cwd = null;
  for (const raw of fs.readFileSync(file, 'utf8').split('\n')) {
    if (!raw) continue;
    let e;
    try { e = JSON.parse(raw); } catch { continue; }
    if (e.type === 'session') { cwd = e.cwd; continue; }
    if (e.type !== 'message') continue;
    const m = e.message, ts = e.timestamp;
    if (m.role === 'toolResult') {
      lines.push({ type: 'user', timestamp: ts, cwd, message: { role: 'user', content: [{ type: 'tool_result', content: '' }] } });
    } else if (m.role === 'user') {
      if (m.attribution && m.attribution !== 'user') continue;
      const text = typeof m.content === 'string' ? m.content : (m.content || []).filter(b => b.type === 'text').map(b => b.text).join('\n');
      if (text.trim()) lines.push({ type: 'user', timestamp: ts, cwd, message: { role: 'user', content: text } });
    } else if (m.role === 'assistant') {
      const u = m.usage || {};
      const content = (m.content || []).flatMap(b => b.type === 'text' ? [{ type: 'text', text: b.text }] : b.type === 'toolCall' ? [toolUse(b)] : []);
      lines.push({
        type: 'assistant', timestamp: ts, cwd,
        message: {
          id: m.responseId || e.id, model: String(m.model || '').split('/').pop(), content,
          usage: { input_tokens: u.input, output_tokens: u.output, cache_read_input_tokens: u.cacheRead, cache_creation_input_tokens: u.cacheWrite },
        },
      });
    }
  }
  if (lines.length) fs.writeFileSync(out, lines.map(l => JSON.stringify(l)).join('\n') + '\n');
  return lines.length;
}

const tmp = fs.mkdtempSync(path.join(os.tmpdir(), 'omp-wrapped-'));
const projects = path.join(tmp, 'projects');
fs.mkdirSync(projects);
try {
  const real = path.join(claudeDir, 'projects');
  if (fs.existsSync(real)) fs.cpSync(real, projects, { recursive: true });
  for (const f of ['history.jsonl', 'stats-cache.json']) if (fs.existsSync(path.join(claudeDir, f))) fs.copyFileSync(path.join(claudeDir, f), path.join(tmp, f));
  let n = 0;
  if (fs.existsSync(ompDir)) {
    for (const slug of fs.readdirSync(ompDir, { withFileTypes: true })) {
      if (!slug.isDirectory()) continue;
      const dir = path.join(ompDir, slug.name);
      const dest = path.join(projects, 'omp' + slug.name);
      for (const f of fs.readdirSync(dir)) {
        if (!f.endsWith('.jsonl')) continue;
        const src = path.join(dir, f);
        if (fs.statSync(src).mtimeMs < since) continue;
        fs.mkdirSync(dest, { recursive: true });
        if (convert(src, path.join(dest, f))) n++;
      }
    }
  }
  console.error(`omp-wrapped: converted ${n} omp sessions from ${ompDir}`);
  const r = spawnSync(process.execPath, [path.join(path.dirname(fileURLToPath(import.meta.url)), 'wrapped.mjs'), ...args], {
    stdio: 'inherit', env: { ...process.env, CLAUDE_CONFIG_DIR: tmp },
  });
  process.exitCode = r.status ?? 1;
} finally {
  fs.rmSync(tmp, { recursive: true, force: true });
}
