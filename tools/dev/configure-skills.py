import json
import re

from paths import infra as root
design = root / 'references/design'
frontend = design / 'frontend-codex-skills'
manifest = json.loads((frontend / 'skills.json').read_text())
names = [skill['name'] for skill in manifest['skills']]
assert len(names) == len(set(names)) == 10
assert set(names) == {path.parent.name for path in (frontend/'skills').glob('*/SKILL.md')}
chosen = {name:frontend/'skills'/name for name in names}
chosen.update({
    'better-design': design/'better-design/skills/better-design',
    'impeccable':design/'impeccable/.agents/skills/impeccable',
    'ui-ux-pro-max':design/'ui-ux-pro-max-skill/.claude/skills/ui-ux-pro-max',
})
for name in ('frontend-design','webapp-testing','canvas-design','brand-guidelines','theme-factory','skill-creator'):
    chosen[name] = design/'skills/skills'/name

def register(directory, name, source):
    directory.mkdir(parents=True, exist_ok=True)
    link = directory / name
    if link.is_symlink() and link.resolve() == source:
        return
    if link.exists() or link.is_symlink():
        raise FileExistsError(f'Preserving existing {link}')
    link.symlink_to(source, target_is_directory=True)

for name, source in chosen.items():
    definition = (source/'SKILL.md').read_text()
    assert re.search(r'^name:\s*'+re.escape(name)+r'\s*$', definition, re.MULTILINE), source
    register(root/'skills',name,source)
    print(f'{name}: {source.relative_to(root)}')
print(f'Configured {len(chosen)} skills including {len(names)} Frontend Codex Skills')
