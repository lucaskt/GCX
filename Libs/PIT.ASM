.model medium, basic
.386

.code
    tick_count    dd 0
    old_int8      dd 0
    chain_cnt     db 3
    is_installed  db 0

    new_int8 proc far
        push  ax
        inc   dword ptr cs:[tick_count]

        dec   byte ptr cs:[chain_cnt]
        jz    short chain_bios

        mov   al, 20h
        out   20h, al
        pop   ax
        iret

    chain_bios:
        mov   byte ptr cs:[chain_cnt], 3
        pop   ax
        jmp   dword ptr cs:[old_int8]
    new_int8 endp

    ; SUB ()
    public inittimer
    inittimer proc far
        cmp   byte ptr cs:[is_installed], 1
        je    short it_done

        push  es
        xor   ax, ax
        mov   es, ax

        cli
        mov   eax, dword ptr es:[8 * 4]
        mov   dword ptr cs:[old_int8], eax
        mov   word ptr es:[8 * 4], offset new_int8
        mov   word ptr es:[8 * 4 + 2], cs

        mov   dword ptr cs:[tick_count], 0
        mov   byte ptr cs:[chain_cnt], 3
        mov   byte ptr cs:[is_installed], 1

        mov   al, 36h
        out   43h, al
        mov   al, 55h
        out   40h, al
        mov   al, 55h
        out   40h, al
        sti

        pop   es
    it_done:
        retf
    inittimer endp

    ; SUB()
    public restoretimer
    restoretimer proc far
        cmp   byte ptr cs:[is_installed], 0
        je    short rt_done

        push  es
        xor   ax, ax
        mov   es, ax

        cli
        mov   al, 36h
        out   43h, al
        xor   al, al
        out   40h, al
        out   40h, al

        mov   eax, dword ptr cs:[old_int8]
        mov   dword ptr es:[8 * 4], eax
        mov   byte ptr cs:[is_installed], 0

        sti
        pop   es
    rt_done:
        retf
    restoretimer endp

    ; FUNCTION &()
    public getticks
    getticks proc far
        mov    dx, word ptr cs:[tick_count + 02]
        mov    ax, word ptr cs:[tick_count]
        retf
    getticks endp

    ; SUB (BYVAL Ticks%)
    public waitticks
    waitticks proc far
        mov   bx, sp
        mov   cx, word ptr ss:[bx + 04]
        or    cx, cx
        jz    wt_done

        mov   ax, word ptr cs:[tick_count]
    wt_loop:
        sti
        hlt
        mov   dx, word ptr cs:[tick_count]
        sub   dx, ax
        cmp   dx, cx
        jb    short wt_loop
    wt_done:
        retf 02
    waitticks endp
end
