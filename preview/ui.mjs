export const uiIcons = await fetch(new URL('./data/ui.json', import.meta.url)).then((response) => {
  if (!response.ok) throw new Error('The preview icon data did not load.');
  return response.json();
});

export function el(tag, attributes = {}, ...children) {
  const node = document.createElement(tag);
  for (const [key, value] of Object.entries(attributes)) {
    if (value == null || value === false) continue;
    if (key.startsWith('on')) node.addEventListener(key.slice(2), value);
    else node.setAttribute(key, value === true ? '' : value);
  }
  node.append(...children.flat().filter((child) => child != null && child !== false));
  return node;
}

export function icon(art, options = {}) {
  if (!art) return null;
  const x = art.x ?? 0;
  const y = art.y ?? 0;
  const middleX = x + art.w / 2;
  const middleY = y + art.h / 2;
  const transform = art.rotate || art.hFlip || art.vFlip
    ? `translate(${middleX} ${middleY}) rotate(${(art.rotate ?? 0) * 90}) scale(${art.hFlip ? -1 : 1} ${art.vFlip ? -1 : 1}) translate(${-middleX} ${-middleY})`
    : '';
  const svg = `<svg xmlns="http://www.w3.org/2000/svg" viewBox="${x} ${y} ${art.w} ${art.h}"><g transform="${transform}">${art.b}</g></svg>`;
  const glyph = el('span', { class: 'glyph', 'aria-hidden': 'true' });
  glyph.style.setProperty('--icon-mask', `url("data:image/svg+xml,${encodeURIComponent(svg)}")`);
  if (options.color) glyph.style.color = options.color;
  if (!options.background) {
    if (options.size) glyph.style.setProperty('--icon-size', `${options.size}px`);
    return glyph;
  }
  const tile = el('span', { class: 'glyph-bg', 'aria-hidden': 'true' }, glyph);
  tile.style.setProperty('--icon-bg', options.background);
  if (options.size) tile.style.setProperty('--icon-size', `${options.size}px`);
  if (options.radius) tile.style.setProperty('--icon-radius', `${options.radius}px`);
  return tile;
}

export function glyph(name, options) {
  return icon(uiIcons[name?.replace(/^lucide:/, '')], options);
}

export function button(text, { symbol, onClick, variant = '', id, disabled = false, title } = {}) {
  const label = title ?? text;
  return el('button', {
    class: `btn ${variant}`,
    id,
    type: 'button',
    disabled,
    title: title ?? undefined,
    'aria-label': label,
    onclick: onClick,
  }, glyph(symbol), text || null);
}

export function row(title, { description, symbol, controls = [], onClick, id, labelFor } = {}) {
  const labelAttributes = labelFor ? { class: 'row-title', for: labelFor } : { class: 'row-title' };
  const copy = el('span', { class: 'row-copy' }, glyph(symbol),
    el('span', {}, el(labelFor ? 'label' : 'span', labelAttributes, title),
      description ? el('span', { class: 'row-desc' }, description) : null));
  const suffix = onClick ? [...controls, glyph('chevron-right')] : controls;
  return el(onClick ? 'button' : 'div', {
    class: `row${onClick ? ' navigation-row' : ''}`,
    type: onClick ? 'button' : null,
    onclick: onClick, id,
  }, copy, suffix.length ? el('div', { class: 'row-controls' }, suffix) : null);
}

export function section(title, { description, symbol, actions = [], id, children } = {}) {
  return el('section', { class: 'section', id },
    el('header', { class: 'section-head' },
      el('div', { class: 'section-title' }, glyph(symbol),
        el('div', {}, el('h2', {}, title), description ? el('p', {}, description) : null)),
      actions.length ? el('div', { class: 'section-actions' }, actions) : null),
    el('div', { class: 'groups' }, children));
}

export function toggle(id, label, checked, onChange) {
  const input = el('input', { id, type: 'checkbox', role: 'switch', 'aria-label': label,
    onchange: (event) => onChange(event.target.checked) });
  input.checked = checked;
  return el('span', { class: 'switch' }, input, el('span', { class: 'switch-track', 'aria-hidden': 'true' }));
}

export function select(id, label, options, value, onChange) {
  const input = el('select', { class: 'select', id, 'aria-label': label, onchange: (event) => onChange(event.target.value) },
    options.map(([key, caption]) => el('option', { value: key }, caption)));
  input.value = value;
  return input;
}

export function quickFind(placeholder, onInput) {
  return el('label', { class: 'search-input' }, glyph('search'), el('input', {
    class: 'text-input', type: 'search', placeholder, 'aria-label': placeholder,
    oninput: (event) => onInput(event.target.value),
  }));
}
