"""Lossless visual D_FILE layout: omitted trailing blanks are ROM NEWLINEs."""
WIDTHS=(26,)+(18,)*8+(17,5,8,22,7,9,11)+(24,)*3+(18,)+(0,)*2+(32,)*2
OFFSETS=tuple(1+sum(w+1 for w in WIDTHS[:r]) for r in range(24))
def compact_image(raw):
    p=bytearray(raw)
    def word(a):return int.from_bytes(p[a-16393:a-16391],'little')
    start,end=word(16396),word(16400)
    assert end-start==793
    original=p[start-16393:end-16393]
    assert original==bytes([118])+b''.join(bytes(32)+bytes([118]) for _ in range(24))
    # Immutable header/coordinates/controls already occupy these row allocations.
    # Install their exact ZX81 glyph bytes in the load image instead of retaining
    # duplicate BASIC PRINT strings on every redraw. No display width is changed.
    rows=[bytearray(w) for w in WIDTHS]
    for r,text in ((0,'WHITE=NORMAL BLACK=INVERSE'),(9,'  A B C D E F G H'),(11,'LEVEL 1'),(12,'E2E4/ENTER/D/U/X/S/1-9')):
        # ZX81 original glyph mapping: A=38, digits=28, punctuation explicitly.
        codes={' ':0,'=':20,'/':24,'-':22}
        encoded=bytes(codes[c] if c in codes else 28+int(c) if c.isdigit() else ord(c)-ord('A')+38 for c in text)
        assert len(encoded)<=len(rows[r]);rows[r][:len(encoded)]=encoded
    display=bytes([118])+b''.join(bytes(row)+bytes([118]) for row in rows)
    delta=len(display)-len(original)
    p[start-16393:end-16393]=display
    for a in (16396,16398,16400,16402,16404,16406,16408,16410,16412):
        value=word(a)
        if value>=end:p[a-16393:a-16391]=(value+delta).to_bytes(2,'little')
    return bytes(p)
