// Post-processing for the CSS that Tailwind generates, so the cheat sheet can
// show concrete values next to theme variables, the way Tailwind CSS
// IntelliSense hovers do:
//
//   padding: calc(var(--spacing) * 4) /* 1rem = 16px */;
//   background-color: var(--color-red-500) /* oklch(63.7% 0.237 25.331) */;
//   @media (width >= 48rem /* 768px */) {

const ROOT_FONT_SIZE_PX = 16;

const DECLARATION = /^(\s*[-\w]+\s*:\s*)(.*);$/;
const AT_RULE = /^(\s*@(?:media|container|supports)\b)(.*)( \{)$/;
const REM = /(^|[^\w.-])(-?(?:\d+\.?\d*|\.\d+))rem\b/g;

/**
 * Removes top-level `@property` rules. Tailwind emits them to register the
 * `--tw-*` custom properties a utility uses; they are the same boilerplate
 * for every utility that touches those properties.
 *
 * @param {string} css
 * @returns {string}
 */
export function stripPropertyRules(css) {
  const kept = [];
  let skipping = false;
  for (const line of css.split('\n')) {
    if (skipping) {
      if (line === '}') skipping = false;
      continue;
    }
    if (line.startsWith('@property ')) {
      skipping = !line.endsWith('}');
      continue;
    }
    kept.push(line);
  }
  return kept.join('\n').trim();
}

/**
 * Appends resolved values as comments after theme variables, evaluable
 * `calc()` expressions and `rem` lengths.
 *
 * @param {string} css Pretty-printed CSS from `candidatesToCss()`.
 * @param {(name: string) => string | null | undefined} resolveTheme Returns
 *   the value of a theme variable such as `--spacing`, or nothing for other
 *   custom properties such as `--tw-shadow`.
 * @returns {string}
 */
export function annotateCss(css, resolveTheme) {
  return css
    .split('\n')
    .map((line) => {
      const declaration = DECLARATION.exec(line);
      if (declaration) {
        const [, head, value] = declaration;
        return `${head}${annotateValue(value, resolveTheme)};`;
      }
      const atRule = AT_RULE.exec(line);
      if (atRule) {
        const [, name, params, brace] = atRule;
        return `${name}${annotateValue(params, () => null)}${brace}`;
      }
      return line;
    })
    .join('\n');
}

/**
 * @param {string} value
 * @param {(name: string) => string | null | undefined} resolveTheme
 */
function annotateValue(value, resolveTheme) {
  /** @type {{ index: number, text: string }[]} */
  const comments = [];
  /** @type {{ start: number, end: number }[]} */
  const explained = [];
  const isExplained = (start, end) => explained.some((r) => r.start <= start && end <= r.end);

  // 1. calc() expressions that reduce to a single value once theme variables
  //    are inlined. When the outer one can't be reduced (it mixes in `--tw-*`
  //    variables, say), try the calc() expressions nested inside it.
  const annotateCalcs = (from, to) => {
    for (const call of findCalls(value, 'calc', from, to)) {
      const inlined = inlineVariables(call.args, resolveTheme);
      const result = inlined === null ? null : evaluate(inlined);
      if (result !== null && result !== call.text) {
        comments.push({ index: call.end, text: withPixels(result) });
        explained.push(call);
      } else {
        annotateCalcs(call.argsStart, call.argsEnd);
      }
    }
  };
  annotateCalcs(0, value.length);

  // 2. Theme variables.
  for (const call of findCalls(value, 'var', 0, value.length, { nested: true })) {
    if (isExplained(call.start, call.end)) continue;
    const [name] = splitFirstArgument(call.args);
    const resolved = resolveTheme(name.trim());
    if (resolved == null) continue;
    // Long theme values such as font stacks span several lines in the theme.
    const singleLine = resolved.replace(/\s+/g, ' ').trim();
    comments.push({ index: call.end, text: describeThemeValue(singleLine, resolveTheme) });
    explained.push(call);
  }

  // 3. Remaining rem lengths.
  for (const match of value.matchAll(REM)) {
    const start = match.index + match[1].length;
    const end = match.index + match[0].length;
    if (isExplained(start, end)) continue;
    comments.push({ index: end, text: `${formatNumber(Number(match[2]) * ROOT_FONT_SIZE_PX)}px` });
  }

  comments.sort((a, b) => b.index - a.index);
  let result = value;
  for (const { index, text } of comments) {
    result = `${result.slice(0, index)} /* ${text.replaceAll('*/', '* /')} */${result.slice(index)}`;
  }
  return result;
}

function describeThemeValue(value, resolveTheme) {
  const pixels = withPixels(value);
  if (pixels !== value) return pixels;
  // e.g. --text-sm--line-height: calc(1.25 / 0.875) ≈ 1.4286
  const calls = findCalls(value, 'calc', 0, value.length);
  if (calls.length === 1 && calls[0].text === value.trim()) {
    const inlined = inlineVariables(calls[0].args, resolveTheme);
    const result = inlined === null ? null : evaluate(inlined);
    if (result !== null) return `${value} ≈ ${result}`;
  }
  return value;
}

function withPixels(value) {
  const pixels = value.replace(REM, (_, before, number) => `${before}${formatNumber(Number(number) * ROOT_FONT_SIZE_PX)}px`);
  return pixels === value ? value : `${value} = ${pixels}`;
}

/**
 * Finds `name(…)` calls between `from` and `to`. Without `nested`, calls
 * inside another match are skipped.
 */
function findCalls(text, name, from, to, { nested = false } = {}) {
  const calls = [];
  let index = from;
  while (index < to) {
    const start = text.indexOf(`${name}(`, index);
    if (start === -1 || start >= to) break;
    if (start > 0 && /[-\w]/.test(text[start - 1])) {
      index = start + name.length;
      continue;
    }
    const argsStart = start + name.length + 1;
    const argsEnd = findClosingParen(text, argsStart);
    if (argsEnd === -1 || argsEnd >= to) break;
    calls.push({
      start,
      end: argsEnd + 1,
      argsStart,
      argsEnd,
      args: text.slice(argsStart, argsEnd),
      text: text.slice(start, argsEnd + 1),
    });
    index = nested ? argsStart : argsEnd + 1;
  }
  return calls;
}

function findClosingParen(text, from) {
  let depth = 0;
  for (let i = from; i < text.length; i++) {
    const char = text[i];
    if (char === '(') depth++;
    else if (char === ')') {
      if (depth === 0) return i;
      depth--;
    }
  }
  return -1;
}

function splitFirstArgument(args) {
  let depth = 0;
  for (let i = 0; i < args.length; i++) {
    const char = args[i];
    if (char === '(') depth++;
    else if (char === ')') depth--;
    else if (char === ',' && depth === 0) return [args.slice(0, i), args.slice(i + 1)];
  }
  return [args, null];
}

/**
 * Replaces `var(--x, fallback)` with theme values, using the fallback for
 * variables outside the theme. Returns null if a variable can't be resolved.
 */
function inlineVariables(text, resolveTheme, depth = 0) {
  if (depth > 8) return null;
  let result = '';
  let index = 0;
  for (const call of findCalls(text, 'var', 0, text.length)) {
    const [name, fallback] = splitFirstArgument(call.args);
    let replacement = resolveTheme(name.trim());
    if (replacement == null && fallback !== null) replacement = fallback;
    if (replacement == null) return null;
    const inlined = inlineVariables(replacement, resolveTheme, depth + 1);
    if (inlined === null) return null;
    result += `${text.slice(index, call.start)}${inlined}`;
    index = call.end;
  }
  return result + text.slice(index);
}

/**
 * Evaluates the arithmetic inside a calc(): numbers with an optional unit,
 * `+ - * /`, parentheses and nested calc(). Returns the result as CSS text,
 * or null for anything else (mixed units, `infinity`, keywords, …).
 *
 * @param {string} expression
 * @returns {string | null}
 */
export function evaluate(expression) {
  const tokens = tokenize(expression);
  if (tokens === null) return null;
  let position = 0;

  const peek = () => tokens[position];
  const parseExpression = () => {
    let left = parseTerm();
    while (left !== null && (peek() === '+' || peek() === '-')) {
      const operator = tokens[position++];
      left = combine(left, operator, parseTerm());
    }
    return left;
  };
  const parseTerm = () => {
    let left = parseFactor();
    while (left !== null && (peek() === '*' || peek() === '/')) {
      const operator = tokens[position++];
      left = combine(left, operator, parseFactor());
    }
    return left;
  };
  const parseFactor = () => {
    const token = tokens[position++];
    if (token === '(') {
      const inner = parseExpression();
      return tokens[position++] === ')' ? inner : null;
    }
    return typeof token === 'object' ? token : null;
  };

  const result = parseExpression();
  if (result === null || position !== tokens.length) return null;
  return formatNumber(result.value) + result.unit;
}

function tokenize(expression) {
  const tokens = [];
  const pattern = /\s+|calc\(|[()*/+]|-?(?:\d+\.?\d*|\.\d+)(?:e[+-]?\d+)?([a-z%]*)|-/giy;
  let match;
  while (pattern.lastIndex < expression.length) {
    match = pattern.exec(expression);
    if (match === null) return null;
    const [text, unit] = match;
    if (/^\s/.test(text)) continue;
    if (text.toLowerCase() === 'calc(') tokens.push('(');
    else if (/^[()*/+-]$/.test(text)) tokens.push(text);
    else tokens.push({ value: Number.parseFloat(text), unit: unit.toLowerCase() });
  }
  // A number glued to the previous number is a binary minus without spaces,
  // which calc() doesn't allow; treat it as invalid.
  for (let i = 1; i < tokens.length; i++) {
    if (typeof tokens[i] === 'object' && typeof tokens[i - 1] === 'object') return null;
  }
  return tokens;
}

function combine(left, operator, right) {
  if (left === null || right === null) return null;
  switch (operator) {
    case '+':
    case '-':
      if (left.unit !== right.unit) return null;
      return { value: operator === '+' ? left.value + right.value : left.value - right.value, unit: left.unit };
    case '*':
      if (left.unit && right.unit) return null;
      return { value: left.value * right.value, unit: left.unit || right.unit };
    case '/':
      if (right.value === 0) return null;
      if (right.unit && right.unit !== left.unit) return null;
      return { value: left.value / right.value, unit: right.unit ? '' : left.unit };
    default:
      return null;
  }
}

function formatNumber(value) {
  if (!Number.isFinite(value)) return String(value);
  const rounded = Number(value.toFixed(4));
  return String(Object.is(rounded, -0) ? 0 : rounded);
}
