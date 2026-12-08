"""Validate the authored leisure registry against the live population atlas (no Godot required)."""
import json
import re
from collections import Counter
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
KINDS_REQUIRED = {'gym', 'board_game', 'fair', 'sauna', 'nightclub', 'adult_cabaret', 'nature'}
SEASONS = {'all', 'spring', 'late_spring', 'summer', 'autumn', 'early_autumn', 'winter'}


def require(ok, message):
    if not ok:
        raise ValueError(message)


def main():
    source = (ROOT / 'game/sim/population.gd').read_text()
    atlas = source.split('const ATLAS := [', 1)[1].split('\n]', 1)[0]
    settlements = set(re.findall(r'^\s*\["([a-z_]+)",', atlas, re.MULTILINE))
    catalog = json.loads((ROOT / 'game/world/data/author_leisure_places.json').read_text())
    places = catalog['places']
    require(catalog['schema_version'] == 1 and len(places) >= 100, 'Expected v1 and at least 100 places')
    for field in ('id', 'name', 'player_activity', 'npc_consequence'):
        values = [p[field].strip().casefold() for p in places]
        require(len(values) == len(set(values)), f'Duplicate {field}')
    counts = Counter(p['settlement_id'] for p in places)
    require(len(settlements) == 20 and set(counts) == settlements, 'Settlement coverage differs from population.gd')
    kinds = {p['kind'] for p in places}
    require(KINDS_REQUIRED <= kinds, 'Missing required leisure type')
    overnight = 0
    for p in places:
        vid = p['id']
        require(re.fullmatch('leisure_' + p['settlement_id'] + '_[a-z0-9_]+', vid), f'{vid}: invalid id')
        require(all(isinstance(p[key], str) and p[key].strip() for key in ('name', 'kind', 'host_role', 'player_activity', 'npc_consequence')), f'{vid}: empty field')
        require(type(p['entry_rub']) is int and p['entry_rub'] >= 0, f'{vid}: invalid price')
        schedule = p['schedule']
        start, end = schedule['opens_minute'], schedule['closes_minute']
        require(all(type(t) is int and 0 <= t < 1440 for t in (start, end)) and start != end, f'{vid}: invalid hours')
        overnight += end < start
        days, seasons = schedule['iso_weekdays'], schedule['seasons']
        require(bool(days) and all(type(d) is int for d in days) and set(days) <= set(range(1, 8)) and len(set(days)) == len(days), f'{vid}: invalid weekdays')
        require(bool(seasons) and set(seasons) <= SEASONS and ('all' not in seasons or len(seasons) == 1), f'{vid}: invalid season')
    require(overnight > 0, 'Missing overnight venues')
    ids = {p['id'] for p in places}
    for route in catalog['household_routes']:
        require(route['venue_id'] in ids and all(route[k].strip() for k in ('worker', 'to_work', 'to_home', 'observable')), 'Invalid household route')
    print(f'PASS {len(places)} distinct places, {len(kinds)} types, {len(counts)} settlements, {overnight} overnight, {len(catalog["household_routes"])} household examples')
    print(' '.join(f'{name}:{count}' for name, count in counts.items()))


if __name__ == '__main__':
    main()
