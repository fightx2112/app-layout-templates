"""The credits the app tracks, picked by hand from data/cards.json.

Each row names a verified source entry and gives the amount for ONE period.
Left out on purpose: insurance, per-booking perks, bonus miles, one-time and
every-four-years benefits, and offers that pay out automatically.
"""

# Set `at` only when the credit works at any place of that kind. A credit tied
# to certain merchants must not be suggested at every restaurant or hotel.
def credit(source, name, amount, period, where, **more):
    return dict(source=source, name=name, amount=amount, period=period,
                where=where, **more)

M, Q, H, Y = 'monthly', 'quarterly', 'semiannual', 'annual'
ENROLL = 'Enrollment required.'

def doordash(source, period, extra=''):
    return credit(source, 'DoorDash promo', 10, period,
                  ['DoorDash non-restaurant orders'], until='2029-12-31',
                  note='Needs an activated DashPass.' + extra)

CREDITS = {
    'The Platinum Card': [
        credit('Hotel/lodging credit', 'Hotel credit', 300, H,
               ['Prepaid Fine Hotels + Resorts via Amex Travel',
                'The Hotel Collection via Amex Travel'],
               note='The Hotel Collection needs a 2-night stay.'),
        credit('Resy credit', 'Resy credit', 100, Q,
               ['U.S. Resy restaurants'], note=ENROLL),
        credit('Digital entertainment credit', 'Digital entertainment credit', 25, M,
               ['Disney+, Hulu, ESPN', 'NYT, WSJ', 'Paramount+, Peacock',
                'YouTube Premium, YouTube TV'], note=ENROLL),
        credit('lululemon credit', 'lululemon credit', 75, Q,
               ['U.S. lululemon stores (not outlets)', 'lululemon.com'], note=ENROLL),
        credit('Uber Cash', 'Uber Cash', 15, M, ['Uber and Uber Eats'],
               note='Add the card to your Uber account. December adds $20 more.'),
        credit('Uber One membership credit', 'Uber One credit', 120, Y,
               ['Auto-renewing Uber One membership']),
        credit('Airline incidental fee credit', 'Airline fee credit', 200, Y,
               ['Fees at one airline you select'],
               note='Select the airline first. Tickets do not count.'),
        credit('CLEAR+ credit', 'CLEAR+ credit', 219, Y,
               ['Auto-renewing CLEAR+ membership']),
        credit('Walmart+ membership credit', 'Walmart+ credit', 12.95, M,
               ['Monthly Walmart+ membership']),
        credit('Oura Ring credit', 'Oura Ring credit', 200, Y, ['ouraring.com'],
               note=ENROLL),
    ],
    'Gold Card': [
        credit('Uber Cash', 'Uber Cash', 10, M, ['Uber and Uber Eats'],
               note='Add the card to your Uber account.'),
        credit('Dining credit', 'Dining credit', 10, M,
               ['Grubhub and Seamless', 'Buffalo Wild Wings', 'Five Guys',
                'The Cheesecake Factory', 'Wonder'], note=ENROLL),
        credit('Resy credit', 'Resy credit', 50, H,
               ['U.S. Resy restaurants'], note=ENROLL),
        credit("Dunkin' credit", "Dunkin' credit", 7, M,
               ["U.S. Dunkin' locations"], note=ENROLL),
    ],
    'Blue Cash Everyday': [
        credit('Disney streaming credit', 'Disney streaming credit', 7, M,
               ['DisneyPlus.com', 'Hulu.com', 'Stream.ESPN.com'], note=ENROLL),
    ],
    'Blue Cash Preferred': [
        credit('Disney streaming credit', 'Disney streaming credit', 10, M,
               ['DisneyPlus.com', 'Hulu.com', 'Stream.ESPN.com'], note=ENROLL),
    ],
    'Sapphire Reserve': [
        credit('Annual travel credit', 'Travel credit', 300, Y,
               ['Travel purchases'], at='Travel'),
        credit('The Edit hotel credit', 'The Edit hotel credit', 500, Y,
               ['The Edit via Chase Travel'],
               note='Prepaid stays of 2+ nights, up to $250 each.'),
        credit('Exclusive Tables dining credit', 'Exclusive Tables credit', 150, H,
               ['Sapphire Reserve Exclusive Tables restaurants']),
        credit('StubHub / viagogo credit', 'StubHub credit', 150, H,
               ['StubHub', 'viagogo'], until='2027-12-31', note='Activate once first.'),
        credit('DoorDash promos', 'DoorDash promos', 35, M, ['DoorDash'],
               until='2029-12-31',
               note='One $15 and two $10 non-restaurant promos. Needs DashPass.'),
        credit('Lyft in-app credit', 'Lyft credit', 10, M, ['Lyft app'],
               until='2027-09-30', note='Add the card to the Lyft app.'),
        credit('Peloton credit', 'Peloton credit', 10, M, ['Peloton membership'],
               until='2027-12-31', note='Activate once first.'),
    ],
    'Sapphire Preferred': [
        credit('Chase Travel hotel credit', 'Hotel credit', 100, Y,
               ['Hotels booked via Chase Travel']),
        doordash('DoorDash $10 non-restaurant promo', M),
    ],
    'Freedom Flex': [doordash('DoorDash $10 quarterly non-restaurant promo', Q)],
    'Freedom Unlimited': [doordash('DoorDash $10 quarterly non-restaurant promo', Q)],
    'Freedom Rise': [doordash('DoorDash/DashPass perk', Q)],
    'Venture X': [
        credit('Capital One Travel credit', 'Travel credit', 300, Y,
               ['Capital One Travel bookings']),
    ],
    'Strata Elite': [
        credit('Annual hotel benefit', 'Hotel benefit', 300, Y,
               ['Hotels via cititravel.com'], note='One stay of 2+ nights.'),
        credit('Splurge credit', 'Splurge credit', 200, Y,
               ['Up to 2 brands you choose'], note='Activate the brands first.'),
        credit('Blacklane credit', 'Blacklane credit', 100, H, ['Blacklane rides']),
    ],
    'Strata Premier': [
        credit('Annual hotel benefit (discount)', 'Hotel discount', 100, Y,
               ['Hotels via cititravel.com'],
               note='One prepaid stay of $500 or more.'),
    ],
    'Autograph Journey': [
        credit('Airline statement credit', 'Airline credit', 50, Y,
               ['Airline purchases of $50 or more']),
    ],
}

PER_YEAR = {M: 12, Q: 4, H: 2, Y: 1}
UNSURE = 'We could not confirm the reset date. Check your account.'

def benefits(card):
    """The app's benefit entries for one card from data/cards.json."""
    out = []
    for row in CREDITS.get(card['card'], []):
        found = [b for b in card['benefits'] if b['name'] == row['source']]
        assert len(found) == 1 and found[0]['verified'], (card['card'], row['source'])
        src = found[0]
        # The row's amount must agree with the source, per period or per year.
        usd = src['amount_usd']
        assert (row['amount'] == usd
                or abs(row['amount'] * PER_YEAR[row['period']] - usd) <= 20), (row, usd)
        note = ' '.join(filter(None, [
            row.get('note'),
            UNSURE if src['reset'] == 'unknown' else None]))
        # The id ties a credit to what users have logged. When renaming a
        # credit, pass id= with its old value.
        b = {'id': row.get('id', row['name'].lower().replace(' ', '-')),
             'name': row['name'], 'listed': True,
             'amount': row['amount'], 'period': row['period'],
             'cardYear': src['reset'] == 'cardmember_year', 'where': row['where']}
        if note:
            b['note'] = note
        if 'at' in row:
            b['category'] = row['at']
        if 'until' in row:
            b['until'] = row['until']
        out.append(b)
    return out
