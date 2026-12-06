import { el, glyph, icon, button, quickFind, select } from './ui.mjs';

const base = new URL('./data/', import.meta.url);
const pageSize = 48;
const credits = {
  lucide: ['Lucide Contributors', 'https://lucide.dev/license/'],
  solar: ['480 Design', 'https://github.com/480-Design/Solar-icon-set'],
  gravity: ['YANDEX LLC', 'https://github.com/gravity-ui/icons/blob/main/LICENSE'],
  craft: ['Eusha', 'https://www.figma.com/community/file/1415718327120418204'],
};
let dataPromise;

async function read(file) {
  const response = await fetch(new URL(file, base));
  if (!response.ok) throw new Error(`Could not load ${file}`);
  return response.json();
}

export const catalogIndex = read('index.json');

function getIcons() {
  dataPromise ??= catalogIndex.then(async ({ packs, aliases }) => {
    const lists = await Promise.all(packs.map(async (pack) => ({
      ...pack,
      records: (await read(`${pack.id}.json`)).map((entry) => ({
        ...entry, ns: pack.id, id: `${pack.id}:${entry.n}`, license: pack.license,
      })),
    })));
    const icons = lists.flatMap(({ records }) => records);
    const byId = new Map(icons.map((entry) => [entry.id, entry]));
    for (const [name, target] of Object.entries(aliases)) {
      const iconRecord = byId.get(target);
      icons.push({ ...iconRecord, n: name, target, ns: 'sf', id: `sf:${name}` });
    }
    return { icons, packs: [...lists, { id: 'sf', title: 'SF-style aliases' }] };
  }).catch((error) => {
    dataPromise = undefined;
    throw error;
  });
  return dataPromise;
}

function catalogArtwork(record, size = 28) {
  if (record.v) return icon(record.v, { size });
  if (record.atlas && record.r) {
    const [x, y, width, height] = record.r;
    const tile = el('span', { class: 'glyph-texture', 'aria-hidden': 'true' });
    tile.style.setProperty('--icon-size', `${size}px`);
    tile.style.setProperty('--atlas-image', `url("${new URL(`craft/${record.a}.png`, base)}")`);
    tile.style.setProperty('--atlas-size', `${1024 * size / width}px ${1024 * size / height}px`);
    tile.style.setProperty('--atlas-position', `${-x * size / width}px ${-y * size / height}px`);
    return tile;
  }
  if (!record.r) {
    const image = el('img', { alt: '', decoding: 'async', 'data-asset': record.a });
    image.addEventListener('error', () => image.replaceWith(unavailable()), { once: true });
    return image;
  }
  return unavailable();
}

function unavailable() {
  return el('span', { class: 'icon-fallback', title: 'Thumbnail unavailable' }, glyph('circle-help'));
}

async function fillThumbnails(container) {
  const images = Array.from(container.querySelectorAll('img[data-asset]'));
  if (!images.length) return;
  const ids = [...new Set(images.map((image) => image.dataset.asset))];
  let urls = {};
  try {
    const response = await fetch(`./thumbnails?ids=${ids.join(',')}`);
    if (response.ok) urls = await response.json();
  } catch {
    // Catalog identifiers stay available if the thumbnail service is unreachable.
  }
  for (const image of images) {
    const url = urls[image.dataset.asset];
    if (url) image.src = url;
    else image.replaceWith(unavailable());
  }
}

export function catalogPage({ notify, initialQuery = '' }) {
  const root = el('div');
  const inspector = el('div');
  const status = el('p', { class: 'icon-state', role: 'status' }, 'Loading icon catalogs…');
  const filters = el('div', { class: 'icon-filters' });
  const grid = el('div', { class: 'catalog-grid' });
  const paging = el('p', {}, 'Page 1');
  const previous = button('Previous', { symbol: 'arrow-left', disabled: true, onClick: () => { page--; render(); } });
  const next = button('Next', { symbol: 'arrow-right', disabled: true, onClick: () => { page++; render(); } });
  const pagination = el('div', { class: 'pagination' }, paging, previous, next);
  let selected;
  let page = 0;
  let pack = 'all';
  let query = initialQuery;
  let fullCatalog = [];
  let filtered = [];

  function showDetails(record) {
    selected = record.id;
    const reference = record.target ? `Maps to ${record.target}` : `rbxassetid://${record.a}`;
    const source = credits[(record.target ?? record.id).split(':')[0]];
    inspector.replaceChildren(el('div', { class: 'icon-inspect groups' },
      el('div', { class: 'icon-inspect-left' }, catalogArtwork(record, 30),
        el('div', {}, el('h2', {}, record.id), el('p', {}, `${reference} · ${record.license} · `,
          el('a', { href: source[1], target: '_blank', rel: 'noopener noreferrer' }, source[0])))),
      button('Copy ID', { symbol: 'copy', onClick: async () => {
        try {
          await navigator.clipboard.writeText(record.id);
          notify(`Copied ${record.id}`);
        } catch {
          const field = el('input', { class: 'text-input', readonly: true, value: record.id, 'aria-label': 'Icon identifier' });
          inspector.append(field);
          field.select();
        }
      } })));
    fillThumbnails(inspector);
    for (const item of grid.querySelectorAll('button')) item.setAttribute('aria-pressed', String(item.dataset.id === selected));
  }

  function render() {
    const total = filtered.length;
    const pages = Math.max(1, Math.ceil(total / pageSize));
    page = Math.max(0, Math.min(page, pages - 1));
    status.textContent = new Intl.NumberFormat().format(total) + (total === 1 ? ' match' : ' matches');
    paging.textContent = `Page ${page + 1} of ${pages}`;
    previous.disabled = page === 0;
    next.disabled = page + 1 >= pages;
    grid.replaceChildren(...filtered.slice(page * pageSize, (page + 1) * pageSize).map((record) =>
      el('button', { class: 'catalog-item', type: 'button', 'data-id': record.id, title: record.id,
        'aria-label': record.id, 'aria-pressed': String(record.id === selected), onclick: () => showDetails(record) },
      catalogArtwork(record), el('small', {}, record.n))));
    if (!total) grid.append(el('p', { class: 'empty' }, 'No icons match those filters.'));
    fillThumbnails(grid);
  }

  function filter() {
    const terms = query.toLowerCase().trim().split(/\s+/).filter(Boolean);
    filtered = fullCatalog.filter((record) =>
      (pack === 'all' || record.ns === pack) && terms.every((term) => `${record.id} ${record.target ?? ''}`.toLowerCase().includes(term)));
    page = 0;
    render();
  }

  root.append(el('header', { class: 'page-intro' }, el('div', {}, el('h1', {}, 'Icon catalog'),
    el('p', {}, 'Find a glyph, inspect its Roblox mapping, and copy the name to use in your UI.'))),
    filters, inspector, status, grid, pagination);

  getIcons().then(({ icons, packs }) => {
    fullCatalog = icons;
    const search = quickFind('Search icon names', (value) => { query = value; filter(); });
    search.querySelector('input').value = query;
    filters.append(search, select('icon-pack', 'Icon catalog', [['all', 'All catalogs'], ...packs.map(({ id, title }) => [id, title])],
      pack, (value) => { pack = value; filter(); }));
    filter();
  }).catch(() => {
    status.textContent = 'Icon data could not be loaded.';
    filters.append(button('Retry', { onClick: () => root.replaceWith(catalogPage({ notify, initialQuery: query })) }));
  });
  return root;
}
