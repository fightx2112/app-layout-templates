#!/usr/bin/env python3
"""Builds app/assets/catalog.json from the checked data: the cards to pick, with
credits, and the rates used for comparisons. The same file is what you publish
for apps to download (see app/README.md).

Only rates that apply to everyday spending are kept. Travel-portal, brand,
rotating, chosen and introductory rates are left out, so estimates run low.
"""
import datetime, json, pathlib, re

from credits import CREDITS, benefits

ROOT = pathlib.Path(__file__).resolve().parent.parent
D, G, F, T, O = 'dining', 'groceries', 'gas', 'travel', 'other'

# Exact category names (lower case) and the spending they cover.
CATEGORIES = {
    'dining': [D], 'restaurants': [D], 'restaurants worldwide': [D],
    'dining, takeout, delivery': [D],
    'u.s. supermarkets': [G], 'grocery stores': [G], 'supermarkets': [G], 'grocery': [G],
    'gas': [F], 'gas stations': [F], 'u.s. gas stations': [F], 'gas and ev charging': [F],
    'other travel': [T],
    'restaurants, travel, gas, transit, streaming, phone plans': [D, T, F],
    'travel (no cap stated) and gas/ev': [T, F],
    'dining, grocery stores, entertainment, streaming': [D, G],
    'other dining': [D],
    'everything else': [O], 'everything': [O], 'other': [O], 'all other': [O],
    'all other purchases': [O], 'all purchases': [O],
    'grocery and dining': [G, D], 'dining and grocery': [D, G],
    'grocery and restaurants': [G, D], 'grocery stores and restaurants': [G, D],
    'restaurants worldwide and u.s. supermarkets': [D, G],
    'gas stations and grocery stores': [F, G], 'gas stations and restaurants': [F, D],
    'grocery, gas, dining': [G, F, D], 'dining, gas, grocery': [D, F, G],
    'gas, grocery, dining': [F, G, D], 'u.s. restaurants, supermarkets, gas': [D, G, F],
    'gas, restaurants, transit': [F, D], 'grocery, dining, takeout': [G, D],
    'dining, groceries, streaming': [D, G], 'grocery, gas/ev, streaming': [G, F],
    'dining and all other travel': [D, T], 'restaurants and eligible travel': [D, T],
    'other travel and restaurants': [T, D],
}
# Points from these programs are not worth about a cent each.
OTHER_CURRENCY = re.compile(
    r'hilton|marriott|bonvoy|ihg|hyatt|wyndham|choice|delta|united|southwest|'
    r'aadvantage|american airlines|aer lingus|british|iberia|aeroplan|atmos|'
    r'jetblue|frontier|alaska|disney', re.I)
# Rewards mostly spendable at one company, or cards that need a membership.
STORE_CARD = re.compile(
    r"williams|t-mobile|bj's|best buy|kohl|macy|saks|wayfair|tractor|cabela|bass pro|"
    r"rei co|\brei\b|amazon|costco|sam's|gap|target|home depot|at&t|meijer|exxon|shop your way|prime visa|doordash|instacart", re.I)
# Rates that depend on something the app cannot know.
CONDITIONAL = re.compile(
    r'first year|first 12 months|introductory|preferred rewards|relationship|'
    r'with prime|membership required|autopay|direct deposit', re.I)

def yearly_cap(note):
    """The yearly spending limit in a note, if it states one plainly."""
    m = re.search(r'\$([\d,]+)(k?)[^.;]*?(?:per|each|a|/)\s*(calendar year|year|quarter|month)', note, re.I)
    if not m:
        return None
    value = float(m[1].replace(',', '')) * (1000 if m[2] else 1)
    return value * {'quarter': 4, 'month': 12}.get(m[3].lower(), 1)

out, catalog = [], []
for c in json.loads((ROOT / 'data/cards.json').read_text()):
    if not (c['type'] == 'personal' and c['annual_fee_verified']
            and c.get('card_status') == 'open'
            and isinstance(c['annual_fee'], (int, float))):
        continue
    if OTHER_CURRENCY.search(c['card']) or STORE_CARD.search(c['card']):
        continue
    rates = {}
    for r in c['rewards']:
        note = r.get('cap_or_notes') or ''
        keys = CATEGORIES.get(str(r.get('category', '')).strip().lower())
        rate = r.get('rate')
        if not (r.get('verified') and keys and isinstance(rate, (int, float))):
            continue
        if CONDITIONAL.search(note):
            continue
        for k in keys:
            # A note such as "cap applies to gas only" must not cap the rest.
            cap = None if 'applies to gas' in note and k != F else yearly_cap(note)
            if k not in rates or rate > rates[k]['rate']:
                rates[k] = {'rate': rate, 'cap': cap,
                            'limits': cap is None and 'applies to gas' not in note and bool(re.search(r'up to|cap|limit|\$\d', note, re.I))}
    # Without a base rate the estimate would be badly wrong.
    if O not in rates:
        continue
    out.append({'issuer': c['issuer'], 'name': c['card'], 'fee': c['annual_fee'], 'rates': rates,
                'url': c.get('official_url')})
    full = f"{c['issuer']} {c['card']}"
    color = next((v for k, v in (('Gold', 'gold'), ('Platinum', 'silver'),
                  ('Sapphire', 'navy'), ('Blue', 'blue')) if k in c['card']), 'black')
    catalog.append({
        'id': full, 'name': full, 'fee': c['annual_fee'], 'color': color,
        'rates': {('Everything' if k == O else k.title()): v['rate']
                  for k, v in rates.items()},
        'benefits': benefits(c)})

missing = set(CREDITS) - {o['name'] for o in out}
assert not missing, missing

# The day the data was checked against the banks. Change it with the data.
CHECKED = '2026-12-25'
path = ROOT / 'app/assets/catalog.json'
new = {'format': 1, 'version': 0, 'checked': CHECKED, 'cards': catalog, 'offers': out}
old = json.loads(path.read_text()) if path.exists() else None
old = old if isinstance(old, dict) else None
# Apps only take a higher version, so it rises whenever anything changes.
if old and {**old, 'version': 0} == new:
    new['version'] = old['version']
else:
    today = int(datetime.date.today().strftime('%Y%m%d')) * 100
    new['version'] = max(today, old['version'] + 1 if old else 0)
path.write_text(json.dumps(new, indent=1) + '\n')
print(len(out), 'cards,', sum(len(c['benefits']) for c in catalog), 'credits, version', new['version'])
