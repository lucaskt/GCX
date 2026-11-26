.model medium, basic
.386

vpage_seg segment para public use16 'FAR_DATA'
    vpage dd 16000 dup (?)
vpage_seg ends

.code
    ; FUNCTION% ()
    public vpageseg
    vpageseg proc far
        mov ax, seg vpage
        retf
    vpageseg endp

    ; FUNCTION% ()
    public vpageoff
    vpageoff proc far
        mov ax, offset vpage
        retf
    vpageoff endp

    ; SUB (X, Y, *Msk, *Img)
    ; Stack:
    ; bp + 16: X
    ; bp + 14: Y
    ; bp + 12: Msk Segment
    ; bp + 10: Msk Offset
    ; bp + 08: Img Segment
    ; bp + 06: Img Offset
    ; bp + 04: Return Segment
    ; bp + 02: Return Offset
    ; bp + 00: old ds
    public putx
    putx proc far
        push  bp
        mov   bp, sp
        push  es

        mov   ax, seg vpage
        mov   es, ax
        mov   di, offset vpage
        mov   dx, word ptr ss:[bp + 14]
        xchg  dh, dl
        add   di, dx
        shr   dx, 02
        add   di, dx
        add   di, word ptr ss:[bp + 16]

        mov   fs, word ptr ss:[bp + 12]
        mov   bx, word ptr ss:[bp + 10]
        mov   gs, word ptr ss:[bp + 08]
        mov   si, word ptr ss:[bp + 06]

        mov   cx, 16
    drawyloop:
            push  cx
            mov   cx, 04
    drawxloop:
                mov   eax, dword ptr fs:[bx]
                mov   edx, dword ptr gs:[si]

                and   dword ptr es:[di], eax
                or    dword ptr es:[di], edx

                add   bx, 04
                add   si, 04
                add   di, 04
            loopnz drawxloop
            add  di, 304
            pop  cx
            dec  cx
        jnz   drawyloop

        pop   es
        pop   bp
        retf  12
    putx endp

    ; SUB (X%, Y%, C%)
    ; Stack:
    ; bx + 08: X%
    ; bx + 06: Y%
    ; bx + 04: C%
    ; bx + 02: Return Segment
    ; bx + 00: Return Offset
    public plot
    plot proc far
        mov   bx, sp
        push  es

        mov   ax, seg vpage
        mov   es, ax        
        mov   di, offset vpage
        mov   dx, word ptr ss:[bx + 06]
        xchg  dh, dl
        add   di, dx
        shr   dx, 02
        add   di, word ptr ss:[bx + 08]
        add   di, dx

        mov   bh, byte ptr ss:[bx + 04]

        mov   byte ptr es:[di], bh

        pop   es
        retf  06
    plot endp

    ; SUB (X1%, X2%, Y%, C%)
    ; Stack:
    ; bp + 12: X1%
    ; bp + 10: X2%
    ; bp + 08: Y%
    ; bp + 06: C%
    ; bp + 04: Return Segment
    ; bp + 02: Return Offset
    ; bp + 00: old bp
    public hline
    hline proc far
        push bp
        mov bp, sp
        push es
        push di

        mov ax, word ptr ss:[bp + 12]
        mov cx, word ptr ss:[bp + 10]
        cmp ax, cx
        jle short hl_ordered
        xchg ax, cx
     hl_ordered:
        sub cx, ax
        inc cx

        mov dx, seg vpage
        mov es, dx
        mov di, offset vpage
        mov dx, word ptr ss:[bp + 08]
        xchg dh, dl
        add di, dx
        shr dx, 02
        add di, dx
        add di, ax

        cld
        mov al, byte ptr ss:[bp + 06]
        rep stosb

        pop di
        pop es
        pop bp
        retf 08
    hline endp

    ; SUB (X%, Y1%, Y2%, C%)
    ; Stack:
    ; bp + 12: X%
    ; bp + 10: Y1%
    ; bp + 08: Y2%
    ; bp + 06: C%
    ; bp + 04: Return Segment
    ; bp + 02: Return Offset
    ; bp + 00: old bp
    public vline
    vline proc far
        push bp
        mov bp, sp
        push es
        push di

        mov ax, word ptr ss:[bp + 10]
        mov cx, word ptr ss:[bp + 08]
        cmp ax, cx
        jle short vl_ordered
        xchg ax, cx
    vl_ordered:
        sub cx, ax
        inc cx

        mov dx, seg vpage
        mov es, dx
        mov di, offset vpage
        xchg ah, al
        add di, ax
        shr ax, 02
        add di, ax
        add di, word ptr ss:[bp + 12]

        mov al, byte ptr ss:[bp + 06]
    vl_loop:
        mov byte ptr es:[di], al
        add di, 320
        loop vl_loop

        pop di
        pop es
        pop bp
        retf 08
    vline endp

    ; SUB (Color%)
    ; Stack:
    ; bx + 06: Color%
    ; bx + 04: Return Segment
    ; bx + 02: Return Offset
    ; bx + 00: es
    public clrscr
    clrscr proc far
        push  es
        mov   bx, sp
        mov   al, byte ptr ss:[bx + 06]
        mov   ah, al
        mov   dx, ax
        shl   eax, 16
        mov   ax, dx

        mov   cx, 16000
        mov   dx, seg vpage
        mov   es, dx
        mov   edi, offset vpage
        cld
        rep   stosd

        pop   es
        retf  02
    clrscr endp

    ; SUB ()
    public dump
    dump proc far
        push  ds
        push  es

        cld

        mov   ax, seg vpage
        mov   ds, ax
        mov   esi, offset vpage

        mov   ax, 0A000h
        mov   es, ax
        xor   edi, edi

        mov   cx, 16000

        rep   movsd

        pop   es
        pop   ds
        retf
    dump endp

    ; SUB()
    public cpuhalt
    cpuhalt proc far
        sti
        hlt
        retf
    cpuhalt endp

    ; SUB (X%, Y%, Color%, String Segment%, String Offset%, String Length%)
    ; Stack:
    ; bp + 16: X%
    ; bp + 14: Y%
    ; bp + 12: Color%
    ; bp + 10: String Segment%
    ; bp + 08: String Offset%
    ; bp + 06: String Length%
    ; bp + 04: Return Segment
    ; bp + 02: Return Offset
    ; bp + 00: old ds
    public printtxt
    printtxt proc far
        push bp
        mov bp, sp
        push ds
        push si
        push es
        push di

        mov cx, word ptr ss:[bp + 06] ; String Length
        or cx, cx
        jz pt_done


        mov ax, seg vpage
        mov es, ax
        mov di, offset vpage
        mov dx, word ptr ss:[bp + 14] ; Y
        xchg dh, dl
        add di, dx
        shr dx, 02
        add di, dx
        add di, word ptr ss:[bp + 16] ; X

        ; Point DS:SI to string data
        mov ds, word ptr ss:[bp + 10] ; String Segment
        mov si, word ptr ss:[bp + 08] ; String Offset

        ; Point FS to VGA BIOS 8x8 ROM font segment 0FFA6h
        mov ax, 0FFA6h
        mov fs, ax

        mov dl, byte ptr ss:[bp + 12]; dl = Color

    pt_char_loop:
        push cx
        push di

        xor ax, ax
        lodsb ; al = next ASCII char, si++
        shl ax, 3
        mov bx, ax
        add bx, 000Eh ; FS:BX = 8x8 glyph bitmap in ROM (FFA6:000E)

        mov cx, 8
    pt_row_loop:
        mov ah, byte ptr fs:[bx]
        inc bx

        test ah, 80h
        jz short pt_p1
        mov byte ptr es:[di], dl
    pt_p1:
        test ah, 40h
        jz short pt_p2
        mov byte ptr es:[di + 1], dl
    pt_p2:
        test ah, 20h
        jz short pt_p3
        mov byte ptr es:[di + 2], dl
    pt_p3:
        test ah, 10h
        jz short pt_p4
        mov byte ptr es:[di + 3], dl
    pt_p4:
        test ah, 08h
        jz short pt_p5
        mov byte ptr es:[di + 4], dl
    pt_p5:
        test ah, 04h
        jz short pt_p6
        mov byte ptr es:[di + 5], dl
    pt_p6:
        test ah, 02h
        jz short pt_p7
        mov byte ptr es:[di + 6], dl
    pt_p7:
        test ah, 01h
        jz short pt_p8
        mov byte ptr es:[di + 7], dl
    pt_p8:
        add di, 320
        loop pt_row_loop

        pop di
        add di, 8
        pop cx
        loop pt_char_loop

    pt_done:
        pop di
        pop es
        pop si
        pop ds
        pop bp
        retf 12
    printtxt endp

    ; SUB()
    public waitvsync
    waitvsync proc far
        retf
        mov al, 1
        mov dx, 3D4h
        out dx, al

        mov dx, 3D5h

    wv_wait_set:
        in al, dx
        test al, 2
        jz wv_wait_set

    wv_wait_clear:
        in al, dx
        test al, 2
        jnz wv_wait_clear

        retf
    waitvsync endp
end