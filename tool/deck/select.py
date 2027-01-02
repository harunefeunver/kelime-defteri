"""Kelime listesi + Tatoeba -> aday kartlar (kelime, tür, seviye, cümle, cümle no).
Kullanım: python3 -I tool/deck/select.py VERI_KLASORU assets/words CIKTI.jsonl"""
import bz2, collections, csv, glob, json, re, sys
data, deck, out = sys.argv[1:4]
LV = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']
POS = {'noun': 'n', 'verb': 'v', 'vern': 'v', 'adjective': 'adj', 'adverb': 'adv', 'preposition': 'prep',
       'conjunction': 'conj', 'pronoun': 'pron', 'determiner': 'det', 'number': 'num', 'interjection': 'ünl', 'modal auxiliary': 'v'}
IRR = {}
for l in '''be am is are was were been being|have has had having|do does did done doing|go goes went gone going|get got gotten getting|make made|take took taken|come came|see saw seen|know knew known|give gave given|find found|think thought|tell told|become became|leave left|feel felt|bring brought|begin began begun|keep kept|hold held|write wrote written|stand stood|hear heard|mean meant|meet met|run ran|pay paid|sit sat|speak spoke spoken|lead led|grow grew grown|lose lost|fall fell fallen|send sent|build built|understand understood|draw drew drawn|break broke broken|spend spent|rise rose risen|drive drove driven|buy bought|wear wore worn|choose chose chosen|seek sought|throw threw thrown|catch caught|deal dealt|win won|forget forgot forgotten|fight fought|teach taught|eat ate eaten|sing sang sung|strike struck|hang hung|shake shook shaken|ride rode ridden|feed fed|shoot shot|drink drank drunk|sink sank sunk|swim swam swum|fly flew flown|steal stole stolen|sleep slept|sell sold|hide hid hidden|bite bit bitten|blow blew blown|freeze froze frozen|tear tore torn|swear swore sworn|sweep swept|weep wept|wake woke woken|bend bent|lend lent|dig dug|stick stuck|sting stung|swing swung|spin spun|cling clung|bind bound|wind wound|grind ground|lay laid|lie lay lain|shine shone|ring rang rung|spring sprang sprung|shrink shrank shrunk|slide slid|creep crept|flee fled|breed bred|bleed bled|forgive forgave forgiven|arise arose arisen|undergo underwent undergone|withdraw withdrew withdrawn|weave wove woven|tread trod trodden|strive strove striven|burn burnt|learn learnt|dream dreamt|spell spelt|spill spilt|light lit|kneel knelt|leap leapt|bear bore borne|beat beaten|overcome overcame|overtake overtook overtaken|mistake mistook mistaken|undertake undertook undertaken|foresee foresaw foreseen|uphold upheld|withhold withheld|withstand withstood|man men|woman women|child children|foot feet|tooth teeth|goose geese|mouse mice|person people|ox oxen|knife knives|life lives|wife wives|leaf leaves|half halves|shelf shelves|wolf wolves|thief thieves|loaf loaves|calf calves|good better best|bad worse worst|criterion criteria|phenomenon phenomena|crisis crises|analysis analyses'''.split('|'):
    IRR[l.split()[0]] = l.split()
NODBL = set('visit open listen offer suffer enter happen answer order cover remember consider deliver discover gather wonder whisper limit edit exit benefit develop target market profit'.split())


def forms(w, pos):
    if ' ' in w:
        h, r = w.rsplit(' ', 1)
        return [f'{h} {x}' for x in (forms(r, 'n') if 'n' in pos else [r])]
    f = [w] + IRR.get(w, [])
    c = re.search(r'[^aeiou]y$', w)
    if 'n' in pos or 'v' in pos:
        f.append(w[:-1] + 'ies' if c else w + 'es' if re.search(r'(s|x|z|ch|sh|o)$', w) else w + 's')
    if 'v' in pos:
        dbl = re.search(r'^[^aeiou]*[aeiou][bdgklmnprtvz]$|[^aeiou][aeiou][bgmnprtl]$', w) and w not in NODBL
        b = w + w[-1] if dbl else w
        irregular = w in IRR
        if not irregular or len(IRR[w]) < 2:
            pass
        f += [w[:-1] + 'ied' if c else w + 'd' if w.endswith('e') else b + 'ed'] if not irregular else []
        f.append(w[:-2] + 'ying' if w.endswith('ie') else w[:-1] + 'ing' if re.search(r'[^eoy]e$', w) else b + 'ing')
    if pos == ['adj'] and len(w) < 7 and w not in IRR:
        s = w[:-1] + 'i' if c else w[:-1] if w.endswith('e') else w + w[-1] if re.search(r'^[^aeiou]*[aeiou][bdgmnt]$', w) else w
        f += [s + 'er', s + 'est']
    return list(dict.fromkeys(f))


BAD = set('''sex sexual sexually sexy rape raped rapist penis vagina breast breasts boob boobs nude naked porn pornography orgasm erotic fuck fucking
shit shitty bitch bastard ass asshole damn whore slut slave slavery nigger negro gay lesbian homosexual prostitute prostitution incest pedophile condom virgin masturbate
suicide kill killed kills killing killer murder murdered murderer hanged corpse dead die died dies dying death hitler nazi nazis jew jews jewish muslim muslims islam islamic christian
christians allah god jesus bible quran church mosque israel israeli palestine palestinian russia russian russians ukraine ukrainian trump putin obama biden erdogan kurdish kurds armenian armenians greek greeks turk turks turkey
terrorist terrorists terrorism cocaine heroin marijuana drunk fat ugly idiot idiots stupid moron hell esperanto tatoeba algeria algerian kabyle kabylie berber boobies pee poop piss crap fart suck sucks retarded abortion torture'''.split())
# Uygulamada kart olmayacak kaba ya da çok hassas kelimeler.
DROP = set('sex sexual sexually sexy rape rapist porn pornography erotic pee poop crap damn whore nude slut suicide negro'.split())

rows = collections.OrderedDict()
for f in ('cefrj/cefrj.csv', 'octa/octa.csv'):
    for r in csv.DictReader(open(f'{data}/{f}')):
        w = r['headword'].split('/')[0].strip()
        p = POS.get(r['pos'])
        if not p or r['CEFR'] not in LV or not re.fullmatch(r"[A-Za-z][A-Za-z' -]+", w) or w.lower() in DROP:
            continue
        rows.setdefault(w.lower() if w != 'I' else w, {'w': w, 'p': []})['p'].append((LV.index(r['CEFR']), p))
level = {}   # her biçim -> seviye sırası, cümlenin zorluğunu ölçmek için
owner = collections.defaultdict(set)
for k, v in rows.items():
    lo = min(a for a, _ in v['p'])
    v['l'] = lo
    v['pos'] = list(dict.fromkeys(p for a, p in v['p'] if a == lo))[:2]
    allp = list(dict.fromkeys(p for _, p in v['p']))
    for f in forms(k, allp):
        level[f] = min(level.get(f, 9), lo)
have = {l.split('|')[0].lower() for f in glob.glob(f'{deck}/??.txt') for l in open(f) if l.strip() and len(l.split('|')) == 5}
for w in have:
    level.setdefault(w, 1)
for w in "i a an the don't doesn't didn't can't won't isn't aren't wasn't weren't couldn't wouldn't shouldn't haven't hasn't hadn't i'm i'll i've i'd you're you'll you've he's she's it's we're we'll we've they're they'll they've that's there's what's let's he'll she'll it'll who's".split():
    level[w] = 0
want = {}
for k, v in rows.items():
    if k in have or any(k != b and k in IRR[b] for b in IRR if b in rows):
        continue
    # çekimli başlıklar (ör. "has") ayrı kart olmaz
    for f in forms(k, v['pos']):
        want.setdefault(f, []).append(k)

DET = set('a an the my your his her its our their this that these those some any no every each another much many more most'.split())
SUBJ = set("to i you he she it we they will would can could should must may might don't doesn't didn't can't won't let's please not never always who i'll you'll we'll he'll she'll they'll".split())
LINK = set('is are was were be been feel feels felt looks look looked seems seem seemed very so too quite really more most became become'.split())
ADPOS = set('of in on at to for with from by about into over after before during'.split())


def fit(pos, toks, i, n, w, form):
    a = toks[i - 1] if i else ''
    b = toks[i + n] if i + n < len(toks) else ''
    s = 0
    if 'n' in pos:
        s = max(s, 3 if a in DET or a.endswith("'s") else 2 if a in ADPOS and a != 'to' else 1 if a not in SUBJ and a not in LINK else -3)
    if 'v' in pos:
        s = max(s, 3 if a in SUBJ else -3 if a in DET else 2 if form != w else 2 if b in DET or b in ('me', 'him', 'them', 'us', 'it') else -1)
    if 'adj' in pos:
        s = max(s, 3 if a in LINK else 2 if a in DET and b and b not in ADPOS and b not in LINK else 0)
    if not set(pos) & {'n', 'v', 'adj'}:
        s = 1
    return s


best = collections.defaultdict(list)
maxn = 3
for line in bz2.open(f'{data}/tato/eng.tsv.bz2', 'rt'):
    sid, _, t = line.rstrip('\n').split('\t')
    if not 15 <= len(t) <= 78 or t[-1] not in '.?!' or not t[0].isupper() or re.search(r'[*|"“”()\d:;/…–—]|\.\.|[.?!] ', t):
        continue
    t = t.replace('’', "'")
    words = re.findall(r"[A-Za-z]+(?:['-][A-Za-z]+)*", t)
    if not 4 <= len(words) <= 13 or any(x[0].isupper() and x != 'I' and not x.startswith("I'") for x in words[1:]):
        continue
    low = [x.lower() for x in words]
    if BAD.intersection(low) or low[0] in ('women', 'men', 'girls', 'boys') or 'women are' in t or 'blood' in low:
        continue
    lv = [level.get(x, level.get(re.sub(r"'s$", '', x), 9)) for x in low]
    unk = lv.count(9)
    if unk > 1 or lv[0] == 9:
        continue
    for i in range(len(low)):
        for n in range(1, maxn + 1):
            if i + n > len(low):
                break
            f = ' '.join(low[i:i + n])
            for k in want.get(f, ()):
                if unk and lv[i] != 9 and rows[k]['l'] < 4:
                    continue
                L = rows[k]['l']
                oth = lv[:i] + lv[i + n:]
                hard = sum(max(0, x - max(L, 1)) for x in oth) + .25 * sum(oth) / len(oth)
                sc = fit(rows[k]['pos'], low, i, n, k, f) * 1.5 - 1.3 * hard - .35 * abs(len(low) - (6 if L < 2 else 8)) - (1 if f != k else 0) - (.8 if i == 0 else 0) - int(sid) / 4e7
                b = best[k]
                b.append((sc, sid, t, f))
                if len(b) > 60:
                    b.sort(reverse=True); del b[12:]
used = set(); n = 0
with open(out, 'w') as o:
    for k, v in sorted(rows.items(), key=lambda e: len(best.get(e[0], ()))):
        c = [x for x in sorted(best.get(k, ()), reverse=True) if x[1] not in used]
        if not c or c[0][0] < -6:
            continue
        sc, sid, t, f = c[0]
        used.add(sid)
        m = re.search(r"(?<![A-Za-z'-])" + r'\W+'.join(map(re.escape, f.split(' '))) + r"(?![A-Za-z-])", t, re.I)
        if not m:
            continue
        o.write(json.dumps({'w': v['w'], 'p': '/'.join(v['pos']), 'l': LV[v['l']], 's': t[:m.start()] + '*' + m[0] + '*' + t[m.end():], 'id': sid, 'sc': round(sc, 1)}, ensure_ascii=False) + '\n'); n += 1
print('aday', n, 'cümlesiz', len([k for k in rows if k not in have]) - n)
