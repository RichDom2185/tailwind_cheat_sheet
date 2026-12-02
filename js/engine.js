// Entry point of the JavaScript bundle the app ships in
// assets/tailwind/engine.js (built by js/build.js). It runs Tailwind CSS's
// own compiler with the default theme inside the app's JavaScript engine
// (QuickJS through the jsf package, or the browser on Flutter Web) and exposes
// a small string-based API on `globalThis.TailwindEngine`.

import { __unstable__loadDesignSystem } from 'tailwindcss';
import defaultCss from 'tailwindcss/index.css';
import { annotateCss, stripPropertyRules } from './annotate.js';

/** @type {Awaited<ReturnType<typeof __unstable__loadDesignSystem>> | null} */
let designSystem = null;
/** @type {Promise<void> | null} */
let loading = null;
/** @type {string[]} */
let classNames = [];
/** @type {Map<string, string[]>} */
let modifiersByClass = new Map();
/** @type {string[]} */
let variants = [];

/** Loads the design system for the default config (`@import "tailwindcss";`). */
function init() {
  loading ??= __unstable__loadDesignSystem(defaultCss).then((system) => {
    const classList = system.getClassList();
    classNames = classList.map(([name]) => name);
    modifiersByClass = new Map(classList.map(([name, { modifiers }]) => [name, modifiers]));
    variants = variantLabels(system);
    designSystem = system;
  });
  return loading;
}

/**
 * Variant prefixes as typed before a colon, e.g. `hover`, `md`, `group-hover`,
 * `@lg`. Arbitrary-value forms (`data-[…]`) are left out, and so are compound
 * prefixes that still need another part (`not-group` needs `-hover`).
 */
function variantLabels(system) {
  const labels = new Set();
  for (const variant of system.getVariants()) {
    if (!variant.isArbitrary) labels.add(variant.name);
    for (const value of variant.values) {
      labels.add(`${variant.name}${variant.hasDash ? '-' : ''}${value}`);
    }
  }
  const candidates = [...labels];
  const css = system.candidatesToCss(candidates.map((label) => `${label}:flex`));
  return candidates.filter((_, index) => css[index] != null);
}

function ready() {
  if (designSystem === null) throw new Error('TailwindEngine.init() has not completed.');
  return designSystem;
}

/**
 * The CSS Tailwind generates for one class (with variants, modifiers and
 * arbitrary values), annotated with resolved theme values. Null if Tailwind
 * doesn't recognize the class.
 *
 * @param {string} candidate
 * @returns {string | null}
 */
function css(candidate) {
  const system = ready();
  const [output] = system.candidatesToCss([candidate]);
  if (output == null) return null;
  return annotateCss(stripPropertyRules(output), (name) => system.resolveThemeValue(name, true));
}

globalThis.TailwindEngine = Object.freeze({
  // Replaced at build time with the bundled tailwindcss version.
  version: __TAILWIND_VERSION__,
  init,
  /** JSON array of every class Tailwind suggests, in Tailwind's order. */
  classNames: () => (ready(), JSON.stringify(classNames)),
  /** JSON array of variant prefixes without the trailing colon. */
  variants: () => (ready(), JSON.stringify(variants)),
  /** JSON array of the modifiers a class accepts, e.g. the `50` in `bg-red-500/50`. */
  modifiers: (className) => (ready(), JSON.stringify(modifiersByClass.get(className) ?? [])),
  css,
});
