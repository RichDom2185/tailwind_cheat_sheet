import assert from 'node:assert/strict';
import { test } from 'node:test';
import { annotateCss, evaluate, stripPropertyRules } from './annotate.js';

const theme = {
  '--spacing': '0.25rem',
  '--color-red-500': 'oklch(63.7% 0.237 25.331)',
  '--text-sm': '0.875rem',
  '--text-sm--line-height': 'calc(1.25 / 0.875)',
  '--container-3xs': '16rem',
  '--font-sans': 'ui-sans-serif, system-ui,\n      "Noto Color Emoji"',
};
const resolve = (name) => theme[name];
const declaration = (value) => annotateCss(`  property: ${value};`, resolve);

test('evaluate() reduces calc() arithmetic to one value', () => {
  assert.equal(evaluate('0.25rem * 4'), '1rem');
  assert.equal(evaluate('0.25rem * -4'), '-1rem');
  assert.equal(evaluate('0.25rem * 0.5'), '0.125rem');
  assert.equal(evaluate('1 / 2 * 100%'), '50%');
  assert.equal(evaluate('1.25 / 0.875'), '1.4286');
  assert.equal(evaluate('calc(0.25rem * 4) * 2'), '2rem');
  assert.equal(evaluate('2rem - 1rem'), '1rem');
  assert.equal(evaluate('(1rem + 1rem) / 2'), '1rem');
});

test('evaluate() gives up on what it cannot reduce', () => {
  assert.equal(evaluate('100% - 1rem'), null);
  assert.equal(evaluate('1rem - 4px'), null);
  assert.equal(evaluate('infinity * 1px'), null);
  assert.equal(evaluate('1rem * 1rem'), null);
  assert.equal(evaluate('1 / 0'), null);
  assert.equal(evaluate('1 -1'), null);
  assert.equal(evaluate('var(--spacing) * 4'), null);
});

test('annotates calc() with theme values and pixels', () => {
  assert.equal(
    annotateCss('.p-4 {\n  padding: calc(var(--spacing) * 4);\n}', resolve),
    '.p-4 {\n  padding: calc(var(--spacing) * 4) /* 1rem = 16px */;\n}',
  );
  assert.equal(declaration('calc(var(--spacing) * -4)'), '  property: calc(var(--spacing) * -4) /* -1rem = -16px */;');
  assert.equal(declaration('calc(1 / 2 * 100%)'), '  property: calc(1 / 2 * 100%) /* 50% */;');
});

test('annotates theme variables', () => {
  assert.equal(declaration('var(--color-red-500)'), '  property: var(--color-red-500) /* oklch(63.7% 0.237 25.331) */;');
  assert.equal(declaration('var(--text-sm)'), '  property: var(--text-sm) /* 0.875rem = 14px */;');
  assert.equal(
    declaration('var(--font-sans)'),
    '  property: var(--font-sans) /* ui-sans-serif, system-ui, "Noto Color Emoji" */;',
  );
  assert.equal(
    declaration('color-mix(in oklab, var(--color-red-500) 50%, transparent)'),
    '  property: color-mix(in oklab, var(--color-red-500) /* oklch(63.7% 0.237 25.331) */ 50%, transparent);',
  );
  assert.equal(
    declaration('var(--tw-leading, var(--text-sm--line-height))'),
    '  property: var(--tw-leading, var(--text-sm--line-height) /* calc(1.25 / 0.875) ≈ 1.4286 */);',
  );
});

test('annotates the calc() nested in one that mixes in non-theme variables', () => {
  assert.equal(
    declaration('calc(calc(var(--spacing) * 4) * var(--tw-space-x-reverse))'),
    '  property: calc(calc(var(--spacing) * 4) /* 1rem = 16px */ * var(--tw-space-x-reverse));',
  );
});

test('adds pixels to plain rem lengths and media queries', () => {
  assert.equal(declaration('40rem'), '  property: 40rem /* 640px */;');
  assert.equal(declaration('0 0.5rem 1rem'), '  property: 0 0.5rem /* 8px */ 1rem /* 16px */;');
  assert.equal(
    annotateCss('@media (width >= 48rem) {\n  @media (hover: hover) {', resolve),
    '@media (width >= 48rem /* 768px */) {\n  @media (hover: hover) {',
  );
});

test('leaves values without theme variables or rem alone', () => {
  for (const value of [
    'var(--tw-inset-shadow), var(--tw-shadow)',
    'calc(infinity * 1px)',
    '1fr auto',
    'flex',
  ]) {
    assert.equal(declaration(value), `  property: ${value};`);
  }
  assert.equal(annotateCss('.hover\\:flex:hover {', resolve), '.hover\\:flex:hover {');
});

test('stripPropertyRules() drops @property registrations', () => {
  const css = [
    '.shadow-md {',
    '  box-shadow: var(--tw-shadow);',
    '}',
    '@property --tw-shadow {',
    '  syntax: "*";',
    '  inherits: false;',
    '}',
    '@property --tw-shadow-color {',
    '  syntax: "*";',
    '}',
    '',
  ].join('\n');
  assert.equal(stripPropertyRules(css), '.shadow-md {\n  box-shadow: var(--tw-shadow);\n}');
});
