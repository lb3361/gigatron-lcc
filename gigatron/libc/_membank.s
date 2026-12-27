

def scope():


    ctrlBits_v5 = 0x1f8
    cons_128k = 'MAP128K' in args.opts
    cons_512k = 'MAP512K' in args.opts
    cons_dblwidth = cons_512k and ('MAP512K_DBLWIDTH' in args.opts)
    cons_dblheight = cons_512k and ('MAP512K_DBLHEIGHT' in args.opts)

    # ------------------------------------------------------------
    # BANKING
    # ------------------------------------------------------------
    
    
    def code_save():
        nohop()
        label('_membank_save')
        LDWI(ctrlBits_v5);PEEK()
        RET()

    module(name='_membank_save.s',
           code=[('EXPORT','_membank_save'),
                 ('CODE','_membank_save',code_save),
                 ('PLACE', '_membank_save', 0x0200, 0x7fff) ] )


    if 'has_BANK' in rominfo:
        def code_ctrlmask():
            nohop()
            label('_membank_ctrlmask')
            LDWI('ctrlMask_v7');PEEK();RET()
        module(name='_membank_ctrlmask.s',
            code=[('EXPORT','_membank_ctrlmask'),
                  ('CODE','_membank_ctrlmask',code_ctrlmask) ] )
    else:
        def code_ctrlmask():
            nohop()
            label('_membank_ctrlmask')
            label('.savx',pc()+1)
            LDI(0xff);RET()
            label('.init')
            LDWI(ctrlBits_v5);PEEK();ST(T0);_BEQ('.initr')
            # -- expander present. assume 128k, test 512k
            #    address 0x8200 will not touch this nohop code.
            _MOVIW('SYS_ExpanderControl_v4_40','sysFn')
            LDWI(0x8200);STW(T1);PEEK();ST(T0+1)
            LD(T0);XORI(0x20);SYS(40);_PEEKV(T1);XORI(0xff);POKE(T1)
            LD(T0);SYS(40);_PEEKV(T1);XORW(T0+1);ST(T0+1) # zero if 512k
            LD(T0);XORI(0x20);SYS(40);_PEEKV(T1);XORI(0xff);POKE(T1)
            LD(T0);SYS(40)
            _MOVIW('.savx', T1)
            LDI(0x3c);POKE(T1)
            LD(T0+1);_BNE('.initr')
            LDI(0x0f);POKE(T1)
            label('.initr')
            RET()
        def code_ctrlmask_magic():
            label('__glink_magic_init')
            words('.init', 0)
        module(name='_membank_ctrlmask.s',
               code=[('EXPORT','_membank_ctrlmask'),
                     ('CODE','_membank_ctrlmask',code_ctrlmask),
                     ('PLACE', '_membank_ctrlmask', 0x0200, 0x7fff),
                     ('DATA','__glink_magic_init',code_ctrlmask_magic, 4, 2) ] )

    def code_restore():
        nohop()
        label('SYS_Bank')
        label('_membank_restore')
        if 'has_BANK' in rominfo:
            LDW(R8);BANK()
        else:
            PUSH();_CALLJ('_membank_ctrlmask');POP();STW(T0)
            _MOVIW('SYS_ExpanderControl_v4_40','sysFn')
            LDWI('ctrlBits_v5');PEEK();_BEQ('.ret')
            STW(T1);XORW(R8);ANDW(T0);XORW(R8);SYS(40);LDW(T1)
        label('.ret')
        RET()

    module(name='sys_bank.s',
           code=[('EXPORT', 'SYS_Bank'),
                 ('EXPORT', '_membank_restore'),
                 ('IMPORT', '_membank_ctrlmask') if not "has_BANK" in rominfo else ('NOP',),
                 ('CODE',  'SYS_Bank', code_restore),
                 ('PLACE', 'SYS_Bank', 0x0200, 0x7fff) ] )


    # ------------------------------------------------------------
    # FRAMEBUFFER AND PROGRAM BANKS
    # ------------------------------------------------------------

    def dobank0():
        if 'has_BANK' in rominfo:
            BANK(); RET()
        else:
            _BRA('.dobank1')
    def dobank1():
        if 'has_BANK' in rominfo:
            BANK(); RET()
        elif args.cpu >= 6:
            label('.dobank1');STW(R8);JNE('SYS_Bank')
        else:
            label('.dobank1');STW(R8);PUSH();_CALLJ('SYS_Bank');POP();RET()

    if cons_512k:
        def code_set_program_bank():
            label('_membank_set_program_bank')
            LDI(0x7c);dobank1()
        def code_set_framebuffer_bank():
            label('_membank_set_framebuffer_bank')
            error("_membank_set_framebuffer_bank() cannot work with -map=512k")
            RET()
        module(name='_membank_set_program_bank.s',
               code=[('EXPORT','_membank_set_program_bank'),
                     ('IMPORT','SYS_Bank') if not 'has_BANK' in rominfo else ('NOP',),
                     ('CODE','_membank_set_program_bank', code_set_program_bank) ] )
        module(name='_membank_set_framebuffer_bank',
               code=[('EXPORT','_membank_set_framebuffer_bank'),
                     ('CODE','_membank_set_framebuffer_bank', code_set_framebuffer_bank) ] )
    elif cons_128k:
        def code_set_framebuffer_bank():
            label('_membank_set_program_bank')
            LDI(0xbc);dobank0()
            label('_membank_set_framebuffer_bank')
            LDI(0x7c);dobank1()
        module(name='_membank_set_framebuffer_bank',
               code=[('EXPORT','_membank_set_program_bank'),
                     ('EXPORT','_membank_set_framebuffer_bank'),
                     ('IMPORT','SYS_Bank') if not 'has_BANK' in rominfo else ('NOP',),
                     ('CODE','_membank_set_framebuffer_bank', code_set_framebuffer_bank) ] )
    else:
        def code_set_framebuffer_bank():
            label('_membank_set_program_bank')
            label('_membank_set_framebuffer_bank')
            RET()
        module(name='_membank_set_framebuffer_bank',
           code=[('EXPORT','_membank_set_program_bank'),
                 ('EXPORT','_membank_set_framebuffer_bank'),
                 ('CODE','_membank_set_framebuffer_bank', code_set_framebuffer_bank) ] )

scope()

# Local Variables:
# mode: python
# indent-tabs-mode: ()
# End:
