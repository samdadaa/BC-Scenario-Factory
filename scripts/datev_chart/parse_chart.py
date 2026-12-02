#!/usr/bin/env python3
"""Parse the line dump of an official DATEV SKR PDF into account records (Python 3 standard library only).

Input : text produced by extract_lines.swift (one line fragment per row: x|y|text, blocks per page column).
Output: list of {no, fn, name} and the additional-function ranges. See build_chart_data.py.
"""
import re
LAB=re.compile(r'^(?:[GKU]\s+)*(?:(AV|AM|S|F|R)\s+)?(\d{4})(?:\s+(\S.*))?$')
MARK=re.compile(r'^(G|K|U|HB|SB|EÜR)$')
RNG=re.compile(r'^-\d{2,4}$')
TAB=re.compile(r'^(\d{4}(-\d{4})?|KU|V|M)$')
def rows(fn):
    out=[]
    for line in open(fn,encoding='utf-8'):
        line=line.rstrip('\n')
        if line.startswith('====='): out.append([]);continue
        x,y,t=line.split('|',2); out[-1].append((float(x),float(y),t.strip()))
    res=[]
    for b in out:
        b.sort(key=lambda r:(-r[1],r[0]))
        rs=[]
        for x,y,t in b:
            if rs and abs(rs[-1][0]-y)<1.2: rs[-1][1].append((x,t))
            else: rs.append([y,[(x,t)]])
        res.append(rs)
    return res
def parse(fn):
    accts=[];ranges=[];reserved=[]
    for bi,rs in enumerate(rows(fn)):
        cur=None;prev=None;cx=None
        right=321.3 if bi%2==0 else 569.2
        for y,fr in rs:
            fr=sorted(f for f in fr if f[0]<right-30)
            while fr and all(MARK.match(k) for k in fr[0][1].split()): fr=fr[1:]
            if not fr: continue
            full=' '.join(t for _,t in fr)
            toks=full.split()
            if toks and all(MARK.match(k) for k in toks): continue
            delta=None if prev is None else prev-y; prev=y
            if toks and all(TAB.match(k) for k in toks):
                if any(k in('KU','V','M') for k in toks): ranges.append(full)
                cur=None;continue
            first=fr[0][1];fx=fr[0][0]; rest=fr[1:]
            m=LAB.match(first)
            if m and m.group(3) and re.match(r'^(und|bis|bzw)\b',m.group(3)) and not m.group(1): m=None
            if m:
                fn_,no,inline=m.group(1) or '',m.group(2),m.group(3) or ''
                rest=[r for r in rest if r[0]>fx+8]
                name=inline
                cx=None
                if rest:
                    rest.sort(); cx=rest[0][0]; name=(name+' '+rest[0][1]).strip()
                    # further fragments at the same x are not expected; ignore noise
                if fn_=='R': reserved.append(no);cur=None;continue
                cur={'no':no,'fn':fn_,'name':name};accts.append(cur);continue
            if RNG.match(first):
                frs=rest
            else: frs=fr
            if not (cur is not None and delta is not None and 0<delta<=11): cur=None; continue
            if not frs: continue
            if cx is None:
                frs=sorted(frs); cx=frs[0][0]; pick=frs[0][1]
            else:
                c=[f for f in frs if abs(f[0]-cx)<=4]
                if not c: continue
                pick=c[0][1]
            cur['name']+='\n'+pick
    return accts,ranges,reserved

def clean(name):
    parts=name.split('\n'); out=''
    for i,p in enumerate(parts):
        if i==0: out=p; continue
        if out.endswith('-'):
            w=p.split(' ')[0]
            if w in ('und','oder','bzw.','sowie','u.','/') : out+=' '+p
            elif w[:1].islower(): out=out[:-1]+p
            else: out+=p
        else: out+=' '+p
    out=re.sub(r'(\s*\d{1,2}\))+\s*$','',out)  # footnote refs
    out=re.sub(r'[¹²³⁰-⁹]+$','',out)
    return re.sub(r'\s+',' ',out).strip()
