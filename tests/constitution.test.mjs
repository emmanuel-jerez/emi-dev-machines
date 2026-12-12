import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { test } from 'node:test';
import { PRINCIPLES } from '../skills/records/scripts/principles.mjs';

function slugs(seed) {
  const section = seed.split(/^# /m).find((part) => part.startsWith('Constitution\n')) ?? '';
  return [...section.matchAll(/^- \*\*[^*]+\*\* \(`([^`]+)`\):/gm)].map((match) => match[1]);
}

test('the shared constitution lists the same principles as agent-records', () => {
  const seed = readFileSync(new URL('../agents/config/AGENTS.md', import.meta.url), 'utf8');
  assert.deepEqual(slugs(seed), PRINCIPLES);
  assert.notDeepEqual(slugs(seed.replace('(`watch`)', '(`see`)')), PRINCIPLES);
});
