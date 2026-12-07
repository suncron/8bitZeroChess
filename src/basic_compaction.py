"""Save ZX81 hidden numeric-float bytes without changing the source frontend.

Only tokenized numeric literals are replaced by VAL string expressions. Line
labels, REM text, variable-name digits and quoted display/control text stay intact.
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
                out.append('VAL "'+number[0]+'"');i=number.end()
            else:
                out.append(char);i+=1
        result.append(match[1]+''.join(out)+ending)
    return ''.join(result)
