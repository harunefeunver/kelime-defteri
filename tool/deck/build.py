"""Adaylar + elle yazılmış anlamlar + CMUdict -> assets/words/*.txt
Kullanım: python3 -I tool/deck/build.py ADAYLAR.jsonl cmudict.dict PROJE_KLASORU
İlk kurulumda yazılmış kartlar (own/*.txt) aynen korunur."""
import collections, glob, json, os, re, sys
cand, cmu, root = sys.argv[1:4]
D = f'{root}/tool/deck'
V = {'AA': 'ɑː', 'AE': 'æ', 'AH': 'ʌ', 'AO': 'ɔː', 'AW': 'aʊ', 'AY': 'aɪ', 'EH': 'e', 'ER': 'ɝː', 'EY': 'eɪ', 'IH': 'ɪ', 'IY': 'iː', 'OW': 'oʊ', 'OY': 'ɔɪ', 'UH': 'ʊ', 'UW': 'uː'}
C = {'B': 'b', 'CH': 'tʃ', 'D': 'd', 'DH': 'ð', 'F': 'f', 'G': 'ɡ', 'HH': 'h', 'JH': 'dʒ', 'K': 'k', 'L': 'l', 'M': 'm', 'N': 'n', 'NG': 'ŋ', 'P': 'p', 'R': 'r', 'S': 's', 'SH': 'ʃ', 'T': 't', 'TH': 'θ', 'V': 'v', 'W': 'w', 'Y': 'j', 'Z': 'z', 'ZH': 'ʒ'}
ON2 = {a + ' ' + b for a, bs in {'P': 'R L Y', 'B': 'R L Y', 'T': 'R W', 'D': 'R W', 'K': 'R L W Y', 'G': 'R L W', 'F': 'R L Y', 'TH': 'R W', 'SH': 'R', 'S': 'P T K M N L W', 'HH': 'Y', 'M': 'Y', 'V': 'Y'}.items() for b in bs.split()}
pron = collections.defaultdict(list)
for l in open(cmu, encoding='utf-8'):
    f = l.split('#')[0].split()
    pron[re.sub(r'\(\d\)$', '', f[0])].append(f[1:])


def ipa1(ph):
    vi = [i for i, p in enumerate(ph) if p[-1].isdigit()]
    mark = {}
    for n, i in enumerate(vi):
        if ph[i][-1] == '0' or len(vi) == 1:
            continue
        s, lo = i, vi[n - 1] + 1 if n else 0
        if n == 0:
            s = 0
        elif i - lo >= 1 and ph[i - 1] != 'NG':
            s = i - 1
            if s - 1 >= lo and ph[s - 1] + ' ' + ph[s] in ON2:
                s -= 1
                if s - 1 >= lo and ph[s - 1] == 'S' and ph[s] in 'PTK':
                    s -= 1
        mark[s] = 'ˈ' if ph[i][-1] == '1' else 'ˌ'
    o = ''
    for i, p in enumerate(ph):
        o += mark.get(i, '')
        b = p.rstrip('012')
        o += C.get(b) or ('ə' if p == 'AH0' else 'ɚ' if p == 'ER0' else 'i' if p == 'IY0' else V[b])
    return o


hand = dict(l.rstrip('\n').split('|') for l in open(f'{D}/pron.txt', encoding='utf-8') if '|' in l)


def ipa(w, pos):
    if w.lower() in hand:
        return hand[w.lower()]
    out = []
    for t in re.split(r'[ -]', w.lower()):
        v = pron.get(t)
        if not v:
            return ''
        # record, present gibi kelimelerde isim başta, fiil sonda vurgulanır
        first = lambda p: next((i for i, x in enumerate([q for q in p if q[-1].isdigit()]) if x[-1] == '1'), 0)
        if len(v) > 1 and len({first(p) for p in v}) > 1 and pos[0] in ('v', 'n'):
            v = sorted(v, key=first, reverse=pos[0] == 'v')
        p = []
        for i, x in enumerate(v[0]):  # parental: pə-ren-təl, history: -təri
            if x == 'ER0' and i + 1 < len(v[0]) and v[0][i + 1][-1].isdigit():
                p += ['AH0', 'R']
            else:
                p.append(x)
        if t.startswith(('un', 'up')) and p[0] == 'AH0':
            p[0] = 'AH2'
        out.append(ipa1(p))
    o = ' '.join(out)
    # iki ana vurgudan ilki ikincil olur; ana vurguya bitişik ikincil vurgu yazılmaz
    for t in o.split(' '):
        n = t
        while n.count('ˈ') > 1:
            n = n.replace('ˈ', 'ˌ', 1)
        n = re.sub(r'ˌ((?:[^aeiouæɑɔəɚɝɪʊʌˈˌ]*)(?:[aeiouæɑɔəɚɝɪʊʌ]ː?)+[^aeiouæɑɔəɚɝɪʊʌˈˌ]*ˈ)', r'\1', n)
        o = o.replace(t, n, 1)
    return o


mean = {}
for f in sorted(glob.glob(f'{D}/meanings/*.txt')):
    for n, l in enumerate(open(f, encoding='utf-8'), 1):
        p = l.rstrip('\n').split('|')
        if p == ['']:
            continue
        assert len(p) >= 2 and p[1] and p[0].lower() not in mean, (f, n, l)
        mean[p[0].lower()] = p[1:] + [''] * (5 - len(p))
# Okuyarak bulunan yanlış anlam / uygunsuz cümle düzeltmeleri; boş alan eskisini korur, son satır geçerlidir
fixed = set()
for l in open(f'{D}/fixes.txt', encoding='utf-8'):
    p = (l.rstrip('\n').split('|') + [''] * 3)[:4]
    if not p[0]:
        continue
    m = mean.get(p[0].lower())
    if m is None or m[0] == '-':
        print('destede yok:', p[0]); continue
    mean[p[0].lower()] = [p[1] or m[0], p[2] or m[1], p[3] or m[2] or m[3], '']
    fixed.add(p[0].lower())
ORD = ['A1', 'A2', 'B1', 'B2', 'C1', 'C2']
files = collections.defaultdict(list); seen = set(); src = []; skipped = missing = 0
for l in ORD:
    p = f'{D}/own/{l.lower()}.txt'
    if os.path.exists(p):
        for line in open(p, encoding='utf-8'):
            if line.strip():
                files[l].append(line.strip()); seen.add(line.split('|')[0].lower())
for x in map(json.loads, open(cand, encoding='utf-8')):
    w = x['w'] if x['w'] not in ('IT', 'Internet') else x['w'].lower()
    m = mean.get(w.lower())
    if m is None:
        missing += 1; print('anlamı yok:', w); continue
    if m[0] == '-':
        skipped += 1; continue
    if w.lower() in seen:
        continue
    tr, sen, pos = m[0], m[1] or x['s'], m[2] or m[3] or x['p']
    if not m[1]:
        src.append(f"{w}\t{x['id']}")
    assert len(re.findall(r'\*[^*]+\*', sen)) == 1 and '|' not in sen + tr, (w, sen)
    files[x['l']].append(f'{w}|{pos}|{ipa(w, pos.split("/"))}|{tr}|{sen}'); seen.add(w.lower())
for l in ORD:
    open(f'{root}/assets/words/{l.lower()}.txt', 'w', encoding='utf-8').write('\n'.join(files[l]) + '\n')
open(f'{D}/sentences.tsv', 'w').write('kelime\ttatoeba_cumle_no\n' + '\n'.join(sorted(src)) + '\n')
print({l: len(files[l]) for l in ORD}, 'toplam', sum(map(len, files.values())), 'atlanan', skipped, 'eksik', missing, 'okunuşsuz', sum(r.split('|')[2] == '' for v in files.values() for r in v), 'tatoeba', len(src))
