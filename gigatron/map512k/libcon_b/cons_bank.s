

def scope():

    # ------------------------------------------------------------
    # LOW LEVEL SCREEN ACCESS
    # ------------------------------------------------------------
    # These functions do not know about the console
    # state and simply access the screen at the provided address.
    # ------------------------------------------------------------

    ctrlBits_v5 = 0x1f8
    videoModeB = 0xa   # >= 0xfc on patched rom
    videoModeC = 0xb   # contain bankinfo on patched rom
    cons_512k = 'MAP512K' in args.opts
    cons_dblwidth = cons_512k and ('MAP512K_DBLWIDTH' in args.opts)
    cons_dblheight = cons_512k and ('MAP512K_DBLHEIGHT' in args.opts)
    if not cons_512k:
        error("This file only makes sense with -map=512k")

    def code_cons_bank():
        nohop()
        # save current bank
        label('_cons_save_current_bank')
        _MOVIW('.savx',R22);
        LDWI(ctrlBits_v5);PEEK();POKE(R22)
        RET()
        # restore_saved_bank
        label('_cons_restore_saved_bank')
        if 'has_BANK' in rominfo:
            label('.savx', pc()+1)
            LDI(0x7c);BANK()
        else:
            _MOVW('sysFn',R21)
            _MOVIW('SYS_ExpanderControl_v4_40','sysFn');
            label('.savx', pc()+1)
            LDI(0x7c);SYS(40)
            _MOVW(R21,'sysFn')
        RET()
        # set extended banking code for
        # accessing screen address in vAC
        label('_cons_set_bank_even')
        _BGE('.wbb1')
        LDI(0xC0);BRA('.wbb3')
        label('.wbb1')
        LDI(0x80);BRA('.wbb3')
        label('_cons_set_bank_odd')
        _BGE('.wbb2')
        LDI(0x40);BRA('.wbb3')
        label('.wbb2')
        LDI(0x00);BRA('.wbb3')
        label('.wbb3')
        if 'has_BANK' in rominfo:
            BANK();
        else:
            STW(R22)
            _MOVW('sysFn',R21)
            _MOVIW('SYS_ExpanderControl_v4_40','sysFn')
            LDWI(ctrlBits_v5);PEEK();XORW(R22);ANDI(0xf);XORW(R22)
            SYS(40)
            _MOVW(R21,'sysFn')
        RET()

    module(name='_cons_bank.s',
           code=[ ('EXPORT', '_cons_save_current_bank'),
                  ('EXPORT', '_cons_restore_saved_bank'),
                  ('EXPORT', '_cons_set_bank_even'),
                  ('EXPORT', '_cons_set_bank_odd'),
                  ('CODE', '_cons_bank', code_cons_bank),
                  ('PLACE', '_cons_bank', 0x0200, 0x7fff) ] )


scope()

# Local Variables:
# mode: python
# indent-tabs-mode: ()
# End:
