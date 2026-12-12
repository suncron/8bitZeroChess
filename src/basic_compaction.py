"""Save ZX81 hidden numeric-float bytes without changing the source frontend.

Numeric literals use VAL strings, SGN PI for one, and NOT PI for zero only at
an expression boundary (NOT has low arithmetic precedence). Line labels, REM
text, variable-name digits and quoted display/control text stay intact.
"""
import re

NUMBER = re.compile(r'(?:\d+(?:\.\d*)?|\.\d+)(?:[Ee][+-]?\d+)?')
LINE = re.compile(r'^(\s*\d+\s+)(.*)$')

def compact_source(source):
    result=[]
    for line in source.splitlines(keepends=True):
        ending='\r\n' if line.endswith('\r\n') else '\n' if line.endswith('\n') else ''
        text=line[:-len(ending)] if ending else line
        match=LINE.match(text)
        if not match or re.match(r'^\s*REM(?:\s|$)',match[2],re.I):
            result.append(line);continue
        body=match[2];out=[];i=0;quoted=False
        while i<len(body):
            char=body[i]
            if char=='"':
                quoted=not quoted
                out.append(char);i+=1;continue
            number=None
            if not quoted and (i==0 or not (body[i-1].isalnum() or body[i-1] in '._$')):
                number=NUMBER.match(body,i)
            if number:
                literal=number[0]
                replacement='VAL "'+literal+'"'
                rest=body[number.end():].lstrip()
                # NOT binds less tightly than arithmetic: NOT PI+1 is zero,
                # not one. Use the tiny zero only at an expression boundary.
                boundary=(not rest or rest[0] in ',;)' or
                          re.match(r'(?:THEN|TO)\b',rest,re.I))
                if literal=='0' and boundary:replacement='NOT PI'
                elif literal=='1':replacement='SGN PI'
                elif literal=='3':replacement='INT PI'
                out.append(replacement);i=number.end()
            else:
                out.append(char);i+=1
        result.append(match[1]+''.join(out)+ending)
    return ''.join(result)

# Dense BASIC labels allow each literal branch to use a one-character CODE
# operand (ZX81 normal-font digits/letters). Only actual line labels and
# literal GOTO/GOSUB operands are rewritten, never other literals or strings.
START_LINE=25
BRANCH=re.compile(r'\b(GOTO|GOSUB)\s+(\d+)\b',re.I)

def dense_source(source):
    pairs=[LINE.match(l) for l in source.splitlines() if l.strip()]
    numbers=[int(m[1]) for m in pairs]
    assert numbers[0]==1 and len(numbers)==len(set(numbers))
    labels={1:1, **{10: 25, 25: 26, 30: 27, 60: 29, 70: 30, 80: 31, 90: 32, 96: 33, 100: 35, 120: 36, 130: 38, 170: 42, 180: 43, 190: 44, 200: 45, 610: 46, 620: 47, 630: 48, 650: 49, 750: 50, 760: 51, 800: 52, 810: 53, 850: 54, 860: 55}}
    assert list(labels)==sorted(labels) and max(labels.values())<=63
    def operand(m):
        n=labels[int(m[2])]
        assert 28<=n<=63, f'No alphanumeric ZX81 glyph for line {n}'
        return m[1]+' CODE "'+'0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ'[n-28]+'"'
    out=[]
    for line in source.splitlines():
        if not line.strip():
            out.append(line);continue
        m=LINE.match(line)
        n=int(m[1]);body=m[2]
        if n!=1:
            parts=body.split('"')
            for i in range(0,len(parts),2):parts[i]=BRANCH.sub(operand,parts[i])
            body='"'.join(parts)
        out.append(f'{labels[n]} {body}')
    return '\n'.join(out)+'\n',labels
