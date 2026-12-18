import test from 'node:test';
import assert from 'node:assert/strict';
import { execFileSync } from 'node:child_process';
import { createHash } from 'node:crypto';
import { existsSync, lstatSync, mkdtempSync, readdirSync, readFileSync, rmSync } from 'node:fs';
import { tmpdir } from 'node:os';
import { dirname, join, resolve } from 'node:path';

const root = resolve(import.meta.dirname, '..');
const read = file => readFileSync(join(root, file), 'utf8');
const digest = bytes => createHash('sha256').update(bytes).digest('hex');

test('Public files exclude local state and private home paths', () => {
  const list = (...options) => execFileSync('git', ['ls-files', '-z', ...options], {
    cwd: root, encoding: 'utf8',
  }).split('\0').filter(Boolean);
  const tracked = list('--cached');
  // Before the first commit there may be no index entries yet.
  const files = tracked.length ? tracked : list('--others', '--exclude-standard');
  assert.ok(files.includes('README.md'));
  const localState = /(^|\/)(\.delegator|\.worktrees|\.workbuddy-ai|\.venv|node_modules|\.env|\.mcp\.json|agents\.manifest\.json)(\/|$)/i;
  const home = /(?:[a-z]:[\\/]+Users[\\/]+|\/(?:home|Users)\/)[^\\/\s<>$]+[\\/]/i;
  for (const file of files) {
    assert.ok(!localState.test(file), 'Local state in public tree: ' + file);
    if (!lstatSync(join(root, file)).isFile() || !/\.(md|txt|jsonl?|[cm]?js|py|toml|ya?ml|go|dart|html|ps1|sh)$/i.test(file)) continue;
    assert.ok(!home.test(read(file)), 'Private user path in ' + file);
  }
});

test('Contributor entry points, D5 module and roadmap anchors agree', () => {
  const docs = ['README.md', 'LICENSE', 'CONTRIBUTING.md', 'rules.md', 'docs/contracts/CONTRACTS.md',
    'docs/architecture/engine/MASTER_TASK_PLAN.md'];
  for (const file of docs) assert.ok(read(file).trim(), file);
  const decisions = read('docs/decisions/DECISIONS.md');
  assert.ok(/^.*\bD5\b.*github\.com\/uset82\/Omai_Engine\b/m.test(decisions), 'D5 Go module path');
  if (existsSync(join(root, 'go.mod'))) {
    assert.match(read('go.mod'), /^module\s+github\.com\/uset82\/Omai_Engine\s*$/m);
  }
  const plan = read('MASTER_TASK_PLAN.md');
  const ids = [...plan.matchAll(/<a id="t-([a-z0-9-]+)"><\/a>/g)].map(match => match[1]);
  assert.equal(ids.length, 54);
  const anchors = new Set(ids);
  assert.equal(anchors.size, ids.length, 'Duplicate task anchor');
  const headings = [...plan.matchAll(/^### ([A-Za-z0-9-]+) — /gm)].map(match => match[1].toLowerCase());
  assert.deepEqual(headings, ids, 'Task headings must match their anchors');
  for (const file of ['MASTER_TASK_PLAN.md', 'README.md', 'CONTRIBUTING.md']) {
    for (const [, id] of read(file).matchAll(/\((?:MASTER_TASK_PLAN\.md)?#t-([a-z0-9-]+)\)/gi)) {
      assert.ok(anchors.has(id), 'Missing task anchor ' + id + ' in ' + file);
    }
  }
});

test('SYN-01 matches its manifest and regenerates byte-for-byte twice', () => {
  const corpus = join(root, 'testdata/synthetic');
  const inventory = JSON.parse(readFileSync(join(corpus, 'MANIFEST.json')));
  assert.equal(inventory.schema_version, 'synthetic_corpus_manifest.v1');
  assert.equal(inventory.generator, 'gen/make_corpora.py');
  const names = ['MANIFEST.json'];
  let total = 0;
  for (const entry of inventory.files) {
    assert.match(entry.path, /^[a-z0-9_-]+\.(txt|jsonl|bin)$/);
    names.push(entry.path);
    const bytes = readFileSync(join(corpus, entry.path));
    assert.equal(bytes.length, entry.bytes, entry.path);
    assert.equal(digest(bytes), entry.sha256, entry.path);
    total += bytes.length;
  }
  assert.equal(total, inventory.total_bytes);
  assert.ok(total > 0);
  const python = process.platform === 'win32' ? 'python' : 'python3';
  const temp = resolve(tmpdir());
  for (let run = 0; run < 2; run++) {
    const out = mkdtempSync(join(temp, 'omai-syn-'));
    try {
      execFileSync(python, ['-I', '-B', join(corpus, 'gen/make_corpora.py'), '--out', out],
        { cwd: out, timeout: 30_000 });
      assert.deepEqual(readdirSync(out).sort(), names.sort());
      for (const name of names) {
        assert.deepEqual(readFileSync(join(out, name)), readFileSync(join(corpus, name)), name);
      }
    } finally {
      assert.ok(dirname(out) === temp && lstatSync(out).isDirectory());
      rmSync(out, { recursive: true, force: true });
    }
  }
});

// C18 is a synthetic protocol example. Only plan and manifest file hashes are real.
const example = name => read('lanes/codex/C18/examples/' + name);
const lines = name => example(name + '.jsonl').trimEnd().split('\n').map(line => JSON.parse(line));
const plan = JSON.parse(example('plan.json'));
const manifest = JSON.parse(example('adapter_manifest.json'));
const report = JSON.parse(example('held_out.json'));

test('C18 plan, adapter and held-out scores are internally consistent', () => {
  assert.equal(plan.schema_version, 'adapter_plan.v1');
  assert.equal(plan.dataset.origin, 'synthetic');
  const splits = plan.dataset.splits;
  assert.deepEqual([splits.train.units, splits.validation.units, splits.test.units], [64, 16, 16]);
  assert.equal(manifest.schema_version, 'adapter_manifest.v1');
  assert.equal(report.schema_version, 'adapter_eval.v1');
  assert.deepEqual(manifest.plan, plan);
  assert.equal(manifest.plan_sha256, digest(example('plan.json')));
  assert.equal(report.manifest_sha256, digest(example('adapter_manifest.json')));
  assert.equal(report.adapter_id, manifest.adapter_id);
  assert.equal(report.environment_sha256, plan.provider.environment_sha256);
  assert.equal(report.split, 'test');
  assert.equal(report.split_sha256, plan.dataset.splits.test.sha256);
  assert.equal(manifest.held_out.split_sha256, report.split_sha256);
  const dimensions = plan.base.targets.reduce((sum, t) => sum + t.in_features + t.out_features, 0);
  assert.equal(manifest.trainable_parameters, plan.lora.rank * dimensions);
  for (const score of [manifest.validation.base, manifest.validation.adapted, report]) {
    assert.ok(score.supervised_tokens > 0);
    assert.equal(score.sum_nats / score.supervised_tokens, score.cross_entropy_nats);
  }
});

function checkTranscript(frames, outcome) {
  let active, seq;
  const operations = [];
  for (const frame of frames) {
    const { kind, op, payload } = frame;
    assert.equal(frame.schema_version, 'worker_frame.v1');
    assert.equal(frame.provider, plan.provider.name);
    if ('environment_sha256' in payload) assert.equal(payload.environment_sha256, plan.provider.environment_sha256);
    if ('adapter_id' in payload) assert.equal(payload.adapter_id, manifest.adapter_id);
    if (kind === 'request') {
      assert.equal(active, undefined);
      active = frame;
      operations.push(op);
      seq = 0;
      if (op === 'capabilities') assert.deepEqual(payload, {});
      if (op === 'train') assert.equal(payload.plan_sha256, manifest.plan_sha256);
      if (['generate', 'eval'].includes(op)) assert.equal(payload.manifest_sha256, report.manifest_sha256);
      if (op === 'eval') assert.ok(['test', 'validation'].includes(payload.split));
      continue;
    }
    assert.ok(active);
    for (const key of ['op', 'request_id', 'run_id']) assert.equal(frame[key], active[key]);
    if (kind === 'cancel') continue;
    assert.equal(frame.seq, ++seq);
    if (kind === 'event') {
      assert.equal(op, 'train');
      if (payload.event === 'step') assert.equal(payload.step, seq - 1);
      continue;
    }
    assert.equal(kind, outcome);
    if (kind === 'error') assert.equal(payload.retryable, false);
    else if (op === 'train') {
      assert.equal(payload.candidate_sha256, report.manifest_sha256);
      assert.equal(payload.completed_steps, manifest.completed_steps);
      assert.equal(seq, manifest.completed_steps + 2, 'Start, steps and result');
    } else if (op === 'eval') {
      assert.equal(active.payload.split, report.split);
      for (const key of ['split', 'split_sha256', 'supervised_tokens', 'sum_nats', 'cross_entropy_nats']) {
        assert.equal(payload[key], report[key], key);
      }
    }
    active = undefined;
  }
  assert.equal(active, undefined);
  assert.deepEqual(operations, outcome === 'result' ? ['capabilities', 'train', 'generate', 'eval'] : ['generate', 'eval']);
}

test('C18 example exchanges pass and each supplied mutation fails', () => {
  const transcripts = { success: lines('success'), failures: lines('failures') };
  const outcomes = { success: 'result', failures: 'error' };
  for (const [name, frames] of Object.entries(transcripts)) checkTranscript(frames, outcomes[name]);
  const mutations = lines('invalid');
  assert.ok(mutations.length >= 10);
  assert.equal(new Set(mutations.map(m => m.case_id)).size, mutations.length, 'Duplicate mutation ID');
  for (const { case_id, transcript, replace_line, frame } of mutations) {
    const frames = transcripts[transcript].slice();
    assert.ok(Number.isInteger(replace_line) && frames[replace_line - 1], case_id);
    frames[replace_line - 1] = frame;
    assert.throws(() => checkTranscript(frames, outcomes[transcript]), assert.AssertionError, case_id);
  }
});
