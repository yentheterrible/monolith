import { el, glyph, button, row, section, select, toggle } from './ui.mjs';
import { catalogIndex, catalogPage } from './catalog.mjs';

const defaults = Object.freeze({
  accentEnabled: true, accent: '#72b4f1', density: 'comfortable', scale: 100,
  hints: true, reducedMotion: false, shortcut: 'Ctrl + K',
});
const storageKey = 'monolith.preview.profiles.v1';
const settings = { ...defaults };
const profiles = new Map([['Default profile', { ...defaults }]]);
try {
  for (const [name, values] of JSON.parse(localStorage.getItem(storageKey) ?? '[]')) {
    if (typeof name !== 'string' || !name.trim() || name.length > 40 || name === 'Default profile' || !values) continue;
    profiles.set(name, normalize(values));
  }
} catch {
  // The built-in profile stays usable if local storage is disabled or corrupt.
}

function normalize(values) {
  return {
    accentEnabled: typeof values.accentEnabled === 'boolean' ? values.accentEnabled : defaults.accentEnabled,
    accent: typeof values.accent === 'string' && /^#[\da-f]{6}$/i.test(values.accent) ? values.accent : defaults.accent,
    density: values.density === 'compact' ? 'compact' : defaults.density,
    scale: typeof values.scale === 'number' && Number.isFinite(values.scale) ? Math.max(80, Math.min(125, values.scale)) : defaults.scale,
    hints: typeof values.hints === 'boolean' ? values.hints : defaults.hints,
    reducedMotion: typeof values.reducedMotion === 'boolean' ? values.reducedMotion : defaults.reducedMotion,
    shortcut: typeof values.shortcut === 'string' && values.shortcut.length < 70 ? values.shortcut : defaults.shortcut,
  };
}

let activeProfile = 'Default profile';
let catalogCount = 0;
let recordFinish;
let toastTimer;
let pageHistory = ['components'];
let historyIndex = 0;
const app = document.querySelector('#app');
const page = el('main', { class: 'page', id: 'page', tabindex: '-1' });
const crumb = el('span', { class: 'crumb' });
const profileLabel = el('strong', {}, activeProfile);
const notices = el('div', { class: 'notice', role: 'status', 'aria-live': 'polite' });
const compactSearchHint = el('kbd', { class: 'hint' }, 'Ctrl K');

const pageNames = { components: 'Components', icons: 'Icon catalog', profiles: 'Profiles' };
const nav = new Map(
  [['components', 'layout-grid'], ['icons', 'layers'], ['profiles', 'folder-open']].map(([id, symbol]) => [
    id, el('button', { class: 'side-link', type: 'button', onclick: () => navigate(id) },
      glyph(symbol, { background: '#353843', size: 24 }), pageNames[id]),
  ]),
);

function notify(message, isError = false) {
  clearTimeout(toastTimer);
  const toast = el('div', { class: `toast${isError ? ' error' : ''}` }, glyph(isError ? 'circle-alert' : 'check'),
    el('span', {}, message), button('', { symbol: 'x', title: 'Dismiss message', variant: 'quiet icon-only', onClick: () => notices.replaceChildren() }));
  notices.replaceChildren(toast);
  toastTimer = setTimeout(() => toast.remove(), 4500);
}

function initializeWindow() {
  const chrome = el('div', { class: 'chrome' },
    button('', { symbol: 'x', title: 'Close preview window', onClick: () => hideWindow('Reopen Monolith') }),
    button('', { symbol: 'minus', title: 'Minimize preview window', onClick: () => hideWindow('Restore Monolith') }),
    button('', { symbol: 'square', title: 'Maximize or restore preview window', onClick: () => shell.classList.toggle('is-maximized') }),
    el('span', { class: 'wordmark' }, 'Monolith'));
  const profile = el('div', { class: 'profile' },
    el('span', { class: 'monolith-mark', 'aria-hidden': 'true' }, el('i'), el('i'), el('i')),
    el('div', { class: 'profile-text' }, profileLabel, el('small', {}, 'Workspace settings')));
  const anchors = [
    ['Appearance', 'palette', 'appearance'],
    ['Input & navigation', 'keyboard', 'input-controls'],
    ['Workspace statistics', 'activity', 'statistics'],
    ['Configuration', 'settings', 'configuration'],
  ];
  const sidebar = el('aside', { class: 'sidebar', 'aria-label': 'Monolith sidebar' }, chrome, profile,
    el('nav', { class: 'side-group', 'aria-label': 'Workspace' }, [...nav.values()]),
    el('nav', { class: 'side-group side-sub', 'aria-label': 'Component sections' },
      el('p', { class: 'side-label' }, 'Component sections'),
      anchors.map(([title, symbol, id]) => el('button', {
        class: 'side-link', type: 'button', onclick: () => openSection(id),
      }, glyph(symbol), title))),
    el('div', { class: 'side-bottom' },
      el('button', { class: 'btn', type: 'button', onclick: () => navigate('icons', true) },
        glyph('search'), 'Find an icon', compactSearchHint)));
  const toolbar = el('div', { class: 'toolbar' },
    el('div', { class: 'history', 'aria-label': 'Navigation history' }, previous, forward),
    crumb, el('div', { class: 'toolbar-actions' },
      button('Reset demo', { symbol: 'rotate-ccw', variant: 'quiet', onClick: reset })));
  return el('div', { class: 'window' }, sidebar, el('div', { class: 'workspace' }, toolbar, page));
}

const previous = button('', { symbol: 'arrow-left', title: 'Go back', onClick: () => moveHistory(-1) });
const forward = button('', { symbol: 'arrow-right', title: 'Go forward', onClick: () => moveHistory(1) });
const shell = initializeWindow();
app.append(shell, notices);

function hideWindow(text) {
  shell.hidden = true;
  const restored = el('div', { class: 'restored' },
    button(text, { symbol: 'square', onClick: () => { restored.remove(); shell.hidden = false; page.focus(); } }));
  app.append(restored);
  restored.querySelector('button').focus();
}

function moveHistory(amount) {
  historyIndex += amount;
  renderPage(true);
}

function navigate(next, focusSearch = false) {
  if (pageHistory[historyIndex] !== next) {
    pageHistory = [...pageHistory.slice(0, historyIndex + 1), next];
    historyIndex++;
    renderPage(true);
  }
  if (focusSearch) {
    const search = page.querySelector('input[type="search"]');
    if (search) search.focus();
    else {
      const observer = new MutationObserver(() => {
        const field = page.querySelector('input[type="search"]');
        if (field) { observer.disconnect(); field.focus(); }
      });
      observer.observe(page, { childList: true, subtree: true });
      setTimeout(() => observer.disconnect(), 2000);
    }
  }
}

function openSection(id) {
  navigate('components');
  const target = document.getElementById(id);
  target?.scrollIntoView({ block: 'start' });
  target?.querySelector('h2')?.focus({ preventScroll: true });
}

function set(key, value) {
  settings[key] = value;
  sync();
}

function sync() {
  const chosen = settings.accentEnabled ? settings.accent : defaults.accent;
  document.documentElement.style.setProperty('--accent', chosen);
  const channels = chosen.slice(1).match(/.{2}/g).map((hex) => Number.parseInt(hex, 16) / 255)
    .map((channel) => channel <= 0.04045 ? channel / 12.92 : ((channel + 0.055) / 1.055) ** 2.4);
  const luminance = channels[0] * 0.2126 + channels[1] * 0.7152 + channels[2] * 0.0722;
  document.documentElement.style.setProperty('--accent-ink', luminance > .179 ? '#0a0c0e' : '#ffffff');
  shell.dataset.density = settings.density;
  shell.dataset.motion = settings.reducedMotion ? 'reduced' : 'normal';
  shell.style.setProperty('--demo-text-size', `${13 * settings.scale / 100}px`);
  profileLabel.textContent = activeProfile;
  compactSearchHint.textContent = settings.shortcut.replaceAll(' + ', ' ');
  for (const node of shell.querySelectorAll('.hint')) node.hidden = !settings.hints;
  const accentValue = page.querySelector('#accent-value');
  if (accentValue) {
    accentValue.disabled = !settings.accentEnabled;
    accentValue.querySelector('.swatch').style.setProperty('--swatch', settings.accent);
    accentValue.querySelector('.accent-hex').textContent = settings.accent.toUpperCase();
  }
  const counters = {
    '#enabled-count': [settings.accentEnabled, settings.hints, settings.reducedMotion].filter(Boolean).length,
    '#profile-count': profiles.size,
    '#icon-count': catalogCount.toLocaleString('en-US'),
  };
  for (const [selector, value] of Object.entries(counters)) {
    const node = page.querySelector(selector);
    if (node) node.textContent = value;
  }
}

function reset() {
  Object.assign(settings, defaults);
  activeProfile = 'Default profile';
  renderPage(false, true);
  notify('Preview settings restored.');
}

function withDialog(title, trigger) {
  const dialog = el('dialog', { 'aria-label': title });
  dialog.addEventListener('close', () => {
    dialog.remove();
    if (trigger?.isConnected) trigger.focus();
  }, { once: true });
  document.body.append(dialog);
  return dialog;
}

function colorDialog(event) {
  const dialog = withDialog('Accent color', event.currentTarget);
  const swatch = el('input', { type: 'color', value: settings.accent, 'aria-label': 'Accent color' });
  const code = el('input', { class: 'text-input', type: 'text', value: settings.accent.toUpperCase(), pattern: '#[0-9a-fA-F]{6}',
    required: true, 'aria-label': 'Hex color', maxlength: 7 });
  swatch.addEventListener('input', () => { code.value = swatch.value.toUpperCase(); });
  code.addEventListener('input', () => { if (code.validity.valid) swatch.value = code.value; });
  const palette = ['#72B4F1', '#B29AE8', '#78CDB3', '#E1BA82', '#F09EAA'].map((color) => {
    const item = el('button', { type: 'button', 'aria-label': color, onclick: () => { code.value = color; swatch.value = color; } });
    item.style.setProperty('--swatch', color);
    return item;
  });
  const form = el('form', { onsubmit: (submit) => {
    submit.preventDefault();
    set('accent', code.value);
    dialog.close();
  } }, el('h2', {}, 'Accent color'),
  el('p', {}, 'Choose a color or enter a six-digit hex value.'),
  el('div', { class: 'color-fields' }, swatch, code),
  el('div', { class: 'palette', 'aria-label': 'Color presets' }, palette),
  el('div', { class: 'dialog-actions' }, button('Cancel', { onClick: () => dialog.close() }),
    el('button', { class: 'btn primary', type: 'submit' }, 'Apply color')));
  dialog.append(form);
  dialog.showModal();
  code.focus();
}

function keyControl() {
  const caption = el('kbd', {}, settings.shortcut);
  const control = el('button', { class: 'btn', type: 'button', 'aria-label': 'Record launcher shortcut' }, caption);
  control.addEventListener('click', () => {
    if (recordFinish) return;
    control.classList.add('recording');
    caption.textContent = 'Press keys';
    function finish() {
      document.removeEventListener('keydown', record, true);
      document.removeEventListener('pointerdown', outside, true);
      recordFinish = undefined;
      control.classList.remove('recording');
      caption.textContent = settings.shortcut;
    }
    function outside(event) {
      if (!control.contains(event.target)) finish();
    }
    function record(event) {
      if (event.key === 'Tab') { finish(); return; }
      event.preventDefault();
      event.stopPropagation();
      if (event.key === 'Escape') { finish(); return; }
      if (['Control', 'Meta', 'Shift', 'Alt', 'AltGraph', 'Dead', 'Unidentified'].includes(event.key) || event.repeat) return;
      const key = event.key === ' ' ? 'Space' : event.key.length === 1 ? event.key.toUpperCase() : event.key;
      set('shortcut', [event.ctrlKey && 'Ctrl', event.altKey && 'Alt', event.shiftKey && 'Shift', event.metaKey && 'Meta', key].filter(Boolean).join(' + '));
      finish();
      notify('Shortcut updated for this preview.');
    }
    recordFinish = finish;
    document.addEventListener('keydown', record, true);
    document.addEventListener('pointerdown', outside, true);
  });
  return control;
}

function profileWrite() {
  try {
    localStorage.setItem(storageKey, JSON.stringify([...profiles].filter(([name]) => name !== 'Default profile')));
    return true;
  } catch {
    return false;
  }
}

function saveDialog(event) {
  const dialog = withDialog('Save profile', event.currentTarget);
  const input = el('input', { class: 'text-input', required: true, maxlength: 40, placeholder: 'For example, Studio setup' });
  const form = el('form', { onsubmit: (submit) => {
    submit.preventDefault();
    const name = input.value.trim();
    if (!name || profiles.has(name)) {
      input.setCustomValidity(name ? 'A profile with that name already exists.' : 'Enter a profile name.');
      input.reportValidity();
      return;
    }
    profiles.set(name, { ...settings });
    activeProfile = name;
    const saved = profileWrite();
    dialog.close();
    renderPage(false, true);
    page.querySelector('#profile-select')?.focus({ preventScroll: true });
    notify(saved ? `Saved ${name}.` : `Saved ${name} for this session. Browser storage is unavailable.`);
  } }, el('h2', {}, 'Save profile'),
  el('label', {}, 'Profile name', input),
  el('div', { class: 'dialog-actions' }, button('Cancel', { onClick: () => dialog.close() }),
    el('button', { class: 'btn primary', type: 'submit' }, 'Save profile')));
  input.addEventListener('input', () => input.setCustomValidity(''));
  dialog.append(form);
  dialog.showModal();
  input.focus();
}

function loadProfile(name) {
  const profile = profiles.get(name);
  if (!profile) return;
  activeProfile = name;
  Object.assign(settings, profile);
  renderPage(false, true);
  page.querySelector('#profile-select')?.focus({ preventScroll: true });
  notify(`Loaded ${name}.`);
}

function exportProfile() {
  const url = URL.createObjectURL(new Blob([JSON.stringify({ version: 1, name: activeProfile, settings }, null, 2)], { type: 'application/json' }));
  const link = el('a', { href: url, download: 'monolith-profile.json' });
  link.click();
  setTimeout(() => URL.revokeObjectURL(url), 2000);
  notify('Profile exported.');
}

function removeDialog(event, name) {
  if (name === 'Default profile' || !profiles.has(name)) return;
  const dialog = withDialog('Remove profile', event.currentTarget);
  dialog.append(el('h2', {}, 'Remove profile'),
    el('p', {}, `Remove the saved profile “${name}” from this browser?`),
    el('div', { class: 'dialog-actions' }, button('Cancel', { onClick: () => dialog.close() }),
      button('Remove', { variant: 'danger', onClick: () => {
        profiles.delete(name);
        if (activeProfile === name) {
          activeProfile = 'Default profile';
          Object.assign(settings, defaults);
        }
        profileWrite();
        dialog.close();
        renderPage(false, true);
        page.querySelector('#profile-select')?.focus({ preventScroll: true });
        notify('Profile removed.');
      } })));
  dialog.showModal();
}

function controlsAppearance() {
  const swatch = el('span', { class: 'swatch', 'aria-hidden': 'true' });
  const accent = el('button', { class: 'btn', id: 'accent-value', type: 'button', 'aria-label': 'Choose accent color', onclick: colorDialog },
    swatch, el('span', { class: 'mono accent-hex' }, settings.accent.toUpperCase()));
  const value = el('output', { for: 'scale' }, `${settings.scale}%`);
  const slider = el('input', { id: 'scale', class: 'range', type: 'range', min: '80', max: '125', value: settings.scale,
    oninput: (event) => { set('scale', Number(event.target.value)); value.textContent = `${settings.scale}%`; } });
  return section('Appearance', { id: 'appearance', symbol: 'palette', description: 'Theme and density settings.',
    children: [
      row('Custom accent', { description: 'Set an accent for active controls.', symbol: 'palette', labelFor: 'accent-switch',
        controls: [accent, toggle('accent-switch', 'Custom accent', settings.accentEnabled, (enabled) => set('accentEnabled', enabled))] }),
      row('Text scale', { description: 'Adjust the size of setting labels.', labelFor: 'scale', controls: [slider, value] }),
      row('Row density', { labelFor: 'density', controls: [select('density', 'Row density',
        [['comfortable', 'Comfortable'], ['compact', 'Compact']], settings.density, (density) => set('density', density))] }),
    ] });
}

function controlsInput() {
  const nested = el('details', { class: 'inset', open: true },
    el('summary', {}, 'Keyboard hints'),
    row('Show shortcuts', { labelFor: 'hints', controls: [toggle('hints', 'Show shortcuts', settings.hints, (enabled) => set('hints', enabled))] }));
  return section('Input & navigation', { id: 'input-controls', symbol: 'keyboard', description: 'Keyboard controls and navigation rows.',
    children: [
      row('Launcher shortcut', { symbol: 'command', controls: [keyControl()] }),
      row('Browse the icon catalog', { symbol: 'layers', onClick: () => navigate('icons') }),
      nested,
    ] });
}

function statistics() {
  const metrics = [
    ['Enabled settings', 'sliders-horizontal', 'enabled-count', 'of 3 toggles'],
    ['Profiles', 'folder-open', 'profile-count', 'available in this browser'],
    ['Icon listings', 'layers', 'icon-count', 'including named aliases'],
  ];
  return section('Workspace statistics', { id: 'statistics',
    children: el('div', { class: 'metrics' }, metrics.map(([label, symbol, id, detail]) => el('div', { class: 'metric' },
      el('span', { class: 'metric-label' }, glyph(symbol), label), el('strong', { id }, '0'), el('small', {}, detail)))) });
}

function configuration(standalone = false) {
  let selected = activeProfile;
  const apply = button('Load', { onClick: () => loadProfile(selected) });
  const remove = button('Remove', { variant: 'quiet danger', disabled: selected === 'Default profile',
    onClick: (event) => removeDialog(event, selected) });
  const menu = select('profile-select', 'Configuration profile', [...profiles.keys()].map((name) => [name, name]), selected,
    (name) => { selected = name; remove.disabled = name === 'Default profile'; });
  menu.classList.add('profile-control');
  return section('Configuration', {
    id: 'configuration', description: 'Save and load settings used in this preview.', symbol: 'folder-open',
    actions: [button('Save profile', { symbol: 'plus', variant: 'primary', onClick: saveDialog })],
    children: [
      row('Saved profile', { labelFor: 'profile-select', controls: [menu, apply, standalone ? remove : null].filter(Boolean) }),
      row('Export configuration', { description: 'Download a JSON snapshot.', controls: [
        button('Export', { symbol: 'arrow-down-to-line', onClick: exportProfile }),
      ] }),
      !standalone ? row('Manage profiles', { onClick: () => navigate('profiles') }) : null,
    ],
  });
}

function advanced() {
  const content = el('div', { class: 'inset' },
    el('p', { class: 'inset-copy custom-content' }, 'This container accepts custom content. Here it hosts a message preview and an action.'),
    row('Test notification', { controls: [button('Send', { symbol: 'arrow-right', onClick: () => notify('Monolith notification preview.') })] }));
  return section('Interaction', { description: 'An optional nested container and extra actions.',
    children: [
      row('Reduce motion', { labelFor: 'motion', controls: [toggle('motion', 'Reduce motion', settings.reducedMotion, (enabled) => set('reducedMotion', enabled))] }),
      content,
    ],
  });
}

function componentsPage() {
  return [
    el('header', { class: 'page-intro' }, el('div', {}, el('h1', {}, 'Component showcase'),
      el('p', {}, 'Explore controls, layouts and profiles in one window.')),
    button('Browse icons', { symbol: 'search', onClick: () => navigate('icons', true) })),
    el('div', { class: 'layout-pair' }, controlsAppearance(), controlsInput()),
    statistics(),
    el('div', { class: 'layout-pair' }, configuration(), advanced()),
  ];
}

function renderPage(focus, keepScroll = false) {
  recordFinish?.();
  const current = pageHistory[historyIndex];
  const scroll = keepScroll ? page.scrollTop : 0;
  for (const [id, control] of nav) {
    if (id === current) control.setAttribute('aria-current', 'page');
    else control.removeAttribute('aria-current');
  }
  previous.disabled = historyIndex === 0;
  forward.disabled = historyIndex === pageHistory.length - 1;
  crumb.textContent = `Showcase / ${pageNames[current]}`;
  if (current === 'icons') page.replaceChildren(catalogPage({ notify }));
  else if (current === 'profiles') {
    page.replaceChildren(el('header', { class: 'page-intro' }, el('div', {}, el('h1', {}, 'Profiles'),
      el('p', {}, 'Manage the configurations saved in this browser.'))), configuration(true));
  } else page.replaceChildren(...componentsPage());
  for (const heading of page.querySelectorAll('h2')) heading.tabIndex = -1;
  page.scrollTop = scroll;
  sync();
  if (focus) page.focus({ preventScroll: true });
}

document.addEventListener('keydown', (event) => {
  if (event.defaultPrevented || event.repeat || document.querySelector('dialog[open]') || shell.hidden || recordFinish) return;
  if (['INPUT', 'TEXTAREA', 'SELECT'].includes(event.target.tagName) || event.target.isContentEditable) return;
  const key = event.key === ' ' ? 'Space' : event.key.length === 1 ? event.key.toUpperCase() : event.key;
  const shortcut = [event.ctrlKey && 'Ctrl', event.altKey && 'Alt', event.shiftKey && 'Shift', event.metaKey && 'Meta', key].filter(Boolean).join(' + ');
  if (shortcut === settings.shortcut) {
    event.preventDefault();
    navigate('icons', true);
  }
});

catalogIndex.then(({ packs, aliases }) => {
  catalogCount = packs.reduce((count, pack) => count + pack.count, Object.keys(aliases).length);
  sync();
}).catch(() => notify('The icon catalog could not be loaded.', true));
renderPage(false);
