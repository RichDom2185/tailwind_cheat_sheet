// Runs the built bundle (assets/tailwind/engine.js) in a context that has only
// ECMAScript built-ins, like the QuickJS runtime the app embeds: no Node.js
// APIs, timers, URL or TextEncoder. Run `pnpm run build` first.

import assert from 'node:assert/strict';
import { readFileSync } from 'node:fs';
import { before, test } from 'node:test';
import vm from 'node:vm';

const source = readFileSync(new URL('../assets/tailwind/engine.js', import.meta.url), 'utf8');
const context = vm.createContext({});
vm.runInContext(source, context, { filename: 'engine.js' });
const engine = context.TailwindEngine;

let initMilliseconds;
before(async () => {
  const start = performance.now();
  await engine.init();
  initMilliseconds = performance.now() - start;
});

test('initializes the design system', (t) => {
  t.diagnostic(`init took ${Math.round(initMilliseconds)}ms`);
});

test('reports the bundled Tailwind version', () => {
  const { version } = JSON.parse(
    readFileSync(new URL('../node_modules/tailwindcss/package.json', import.meta.url), 'utf8'),
  );
  assert.equal(engine.version, version);
});

test('lists every class of the default theme', () => {
  const classNames = JSON.parse(engine.classNames());
  assert.ok(classNames.length > 20000, `only ${classNames.length} classes`);
  for (const name of ['p-4', '-mt-4', 'bg-red-500', 'text-sm', 'grid-cols-3', 'sr-only']) {
    assert.ok(classNames.includes(name), name);
  }
});

test('lists variant prefixes that compile on their own', () => {
  const variants = JSON.parse(engine.variants());
  for (const name of ['hover', 'md', 'dark', 'group-hover', 'peer-focus', 'not-first', '@md', 'max-lg', 'aria-checked']) {
    assert.ok(variants.includes(name), name);
  }
  for (const name of ['not-group', 'group-data', 'data', 'supports']) {
    assert.ok(!variants.includes(name), name);
  }
});

test('lists the modifiers a class accepts', () => {
  assert.ok(JSON.parse(engine.modifiers('bg-red-500')).includes('50'));
  assert.deepEqual(JSON.parse(engine.modifiers('p-4')), []);
  assert.deepEqual(JSON.parse(engine.modifiers('not-a-class')), []);
});

test('generates annotated CSS for a class', () => {
  assert.equal(engine.css('p-4'), '.p-4 {\n  padding: calc(var(--spacing) * 4) /* 1rem = 16px */;\n}');
});

test('generates CSS for variants, modifiers and arbitrary values', () => {
  const hover = engine.css('md:hover:bg-red-500');
  assert.match(hover, /@media \(width >= 48rem \/\* 768px \*\/\)/);
  assert.match(hover, /background-color: var\(--color-red-500\) \/\* oklch\(63\.7% 0\.237 25\.331\) \*\//);
  assert.match(engine.css('bg-red-500/50'), /color-mix\(in oklab, var\(--color-red-500\) \/\* oklch\([^)]*\) \*\/ 50%, transparent\)/);
  assert.match(engine.css('grid-cols-[1fr_auto]'), /grid-template-columns: 1fr auto;/);
});

test('leaves out @property rules', () => {
  const css = engine.css('shadow-md');
  assert.match(css, /box-shadow:/);
  assert.doesNotMatch(css, /@property/);
});

test('returns null for classes Tailwind does not know', () => {
  assert.equal(engine.css('not-a-class'), null);
  assert.equal(engine.css('hover:'), null);
});
