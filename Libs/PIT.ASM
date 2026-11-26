.model medium, basic
.386

.code
    tick_count    dd 0
    old_int8      dd 0
    chain_acc     dw 0
    is_installed  db 0

    new_int8 proc far
        push  ax
        inc   dword ptr cs:[tick_count]

        add   word ptr cs:[chain_acc], 182
        cmp   word ptr cs:[chain_acc], 600
        jb    short no_chain
        sub   word ptr cs:[chain_acc], 600

        pop   ax
        jmp   dword ptr cs:[old_int8]

    no_chain:
        mov   al, 20h
        out   20h, al
        pop   ax
        iret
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
        mov   word ptr cs:[chain_acc], 0
        mov   byte ptr cs:[is_installed], 1

        ; PIT channel 0, mode 3, 16-bit count.
        mov   al, 36h
        out   43h, al

        ; Divisor 0x4D9E = 19886 => approximately 60 Hz.
        mov   al, 9Eh
        out   40h, al
        mov   al, 4Dh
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
        jz    short wt_done

        mov   eax, dword ptr cs:[tick_count]
        mov   esi, eax
        xor   ecx, ecx
        mov   cx, word ptr ss:[bx + 04]
    wt_loop:
        sti
        hlt

        mov   edx, dword ptr cs:[tick_count]
        sub   edx, esi
        cmp   edx, ecx
        jb    short wt_loop

    wt_done:
        retf 02
    waitticks endp
end
