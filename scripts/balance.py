#!/usr/bin/env python3
"""Balance model for abilities, class skills and hero classes (shared data, both clients).

Every ability and class skill is scored as power per second of cooldown:
damage (scaled by how many enemies the area reaches) + burns, echoes and pulses
+ crowd control (root, slow, push) + defence (shield, phase, heal) + mobility (dash, haste).
Hero classes are scored as offence x defence x utility, with the passive and the class
skill folded in. The script prints the tables and exits non-zero when anything leaves
its band, so unreal/Tests/test_data.py keeps the numbers honest.

python3 scripts/balance.py [--quiet]
"""
import json
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[1]
DATA = ROOT / 'unreal/Content/Data'
# Ability tuning (combat_rules.gd ABILITIES and NexoCombatTuning.h) with cooldowns from abilities.json.
ABILITIES = [
    {'name': 'Magma Forge', 'damage': 24, 'radius': 5.5, 'burn': 2.5},
    {'name': 'Coral Surge', 'damage': 22, 'radius': 7.5, 'push': 3},
    {'name': 'Rime Barrier', 'damage': 10, 'radius': 6, 'slow': 3, 'shield': 2.5},
    {'name': 'Rootstrider Call', 'damage': 26, 'radius': 5.5, 'root': 4},
    {'name': 'Shade Step', 'damage': 0, 'radius': 0, 'phase': .55, 'dash': 2.9},
    {'name': 'Star Rift', 'damage': 32, 'radius': 7.5, 'push': -2},
    {'name': 'Hyper Fold', 'damage': 36, 'radius': 4, 'phase': .45, 'dash': 2.9},
    {'name': 'Quantum Echo', 'damage': 18, 'radius': 7.5, 'root': 1, 'echo': True},
    {'name': 'Devil Nova', 'damage': 48, 'radius': 5.5, 'push': 3},
]
BAND = .12        # abilities and class skills: within +-12 % of the mean power per second
CLASS_BAND = .08  # hero classes: within +-8 % of the mean score
BURN_TICKS = 6


def reach(radius, cone):
    """How many average enemies an area reaches, relative to a 5 m circle (1.0)."""
    if radius <= 0:
        return 0.0
    area = 3.14159 * radius * radius * ((cone / 360.0) if cone else 1.0)
    return min(2.2, max(.55, (area / 78.5) ** .5))


def power(s):
    hits = s.get('pulses', 1) + (.5 if s.get('echo') else 0)
    damage = s.get('damage', 0) * reach(s.get('radius', 0), s.get('cone', 0)) * hits
    damage += s.get('burn', 0) * BURN_TICKS * .8 * reach(s.get('radius', 0), s.get('cone', 0))
    control = s.get('root', 0) * 6 + s.get('slow', 0) * 2.5 + abs(s.get('push', 0)) * 2
    defence = s.get('shield', 0) * 11 + s.get('phase', 0) * 22 + s.get('heal', 0) * 110 + s.get('lifesteal', 0) * damage
    mobility = s.get('dash', 0) * 2.2 + (s.get('haste', 1) - 1) * s.get('hasteSeconds', 0) * 28
    return damage + control + defence + mobility


PASSIVE = {  # kind -> (component, value from the passive's numbers)
    'fortify': ('def', lambda p: p['value'] * .4), 'ability_echo': ('off', lambda p: p['value'] * .25),
    'cooldown_on_kill': ('off', lambda p: p['value'] * .05), 'regen': ('def', lambda p: p['value'] * .022),
    'riposte': ('off', lambda p: (p['value'] - 1) * .07), 'lock_damage': ('off', lambda p: (p['value'] - 1) * .3),
    'kill_pulse': ('off', lambda p: p['value'] * .0045), 'xp': ('util', lambda p: (p['value'] - 1) * .3),
    'stamina': ('util', lambda p: (p['value'] - 1) * .2), 'low_health_damage': ('off', lambda p: (p['value'] - 1) * .2),
    'last_stand': ('def', lambda p: p['value'] * .035), 'kill_heal': ('def', lambda p: p['value'] * .005),
    'ignite': ('off', lambda p: p['value'] * .011), 'ambush': ('off', lambda p: (p['value'] - 1) * .09),
    'radius': ('off', lambda p: (p['value'] - 1) * .28), 'slow_on_hit': ('def', lambda p: p['value'] * .04),
    'burn_melee': ('off', lambda p: p['value'] * .016)}


def class_score(c, skill_mean):
    st = c['stats']
    kind, value = PASSIVE[c['passive']['kind']]
    bonus = value(c['passive'])
    off = st['damage'] * (.55 * st['melee'] + .45 * st['ability']) * (1 / st['cooldown']) ** .35 * (1 + (bonus if kind == 'off' else 0))
    dfn = st['health'] / (1 - st['armor']) * (1 + (bonus if kind == 'def' else 0))
    util = st['speed'] ** .6 * st['stamina'] ** .2 * (1 + (bonus if kind == 'util' else 0))
    skill = power(c['skill']) / c['skill']['cooldown'] / skill_mean
    return off * dfn * util * (1 + (skill - 1) * .15), off, dfn, util, skill


def main():
    quiet = '--quiet' in sys.argv
    cooldowns = [a['cooldown'] for a in json.loads((DATA / 'abilities.json').read_text())['abilities']]
    heroes = json.loads((DATA / 'heroes.json').read_text())['classes']
    failures = []
    rows = [(a['name'], power(a) / cd, cd) for a, cd in zip(ABILITIES, cooldowns)]
    mean = sum(r[1] for r in rows) / len(rows)
    if not quiet: print('FÄHIGKEITEN (Wert pro Sekunde Abklingzeit, Mittel %.2f)' % mean)
    for name, p, cd in rows:
        flag = abs(p / mean - 1) > BAND
        if flag: failures.append('Fähigkeit %s %.0f %%' % (name, (p / mean - 1) * 100))
        if not quiet: print('  %-18s %5.2f  %+5.0f %%  cd %4.1f s%s' % (name, p, (p / mean - 1) * 100, cd, '  <<' if flag else ''))
    skills = [(c['name'], c['skill']['name'], power(c['skill']) / c['skill']['cooldown']) for c in heroes]
    skill_mean = sum(s[2] for s in skills) / len(skills)
    if not quiet: print('KLASSENFÄHIGKEITEN (Mittel %.2f)' % skill_mean)
    for cls, name, p in skills:
        flag = abs(p / skill_mean - 1) > BAND
        if flag: failures.append('Klassenfähigkeit %s %.0f %%' % (name, (p / skill_mean - 1) * 100))
        if not quiet: print('  %-14s %-18s %5.2f  %+5.0f %%%s' % (cls, name, p, (p / skill_mean - 1) * 100, '  <<' if flag else ''))
    scores = [(c['name'], *class_score(c, skill_mean)) for c in heroes]
    class_mean = sum(s[1] for s in scores) / len(scores)
    if not quiet: print('HELDENKLASSEN (Angriff x Verteidigung x Nutzen, Mittel %.3f)' % class_mean)
    for name, score, off, dfn, util, skill in scores:
        flag = abs(score / class_mean - 1) > CLASS_BAND
        if flag: failures.append('Klasse %s %.0f %%' % (name, (score / class_mean - 1) * 100))
        if not quiet: print('  %-14s %5.3f  %+5.0f %%  A %.2f  V %.2f  N %.2f  K %.2f%s' % (name, score, (score / class_mean - 1) * 100, off, dfn, util, skill, '  <<' if flag else ''))
    if failures:
        print('AUSSERHALB DES BANDS: ' + '; '.join(failures))
        return 1
    print('PASS balance: %d Fähigkeiten, %d Klassenfähigkeiten und %d Klassen im Band' % (len(rows), len(skills), len(scores)))
    return 0


if __name__ == '__main__':
    sys.exit(main())
