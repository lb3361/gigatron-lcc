

def scope():

    def code_bank():
        # Clobbers R21, R22
        nohop()
        ## save current bank
        label('_cons_save_current_bank')
        _MOVIW('.savx',R22);
        LDWI('ctrlBits_v5');PEEK();POKE(R22)
        RET()
        ## restore_saved_bank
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
        ## set video bank
        label('_cons_set_bank')
        if 'has_BANK' in rominfo:
            LDI(0x7c);BANK()
        else:
            _MOVW('sysFn',R21)
            _MOVIW('SYS_ExpanderControl_v4_40','sysFn');
            LDWI('ctrlBits_v5');PEEK();ANDI(0xf);ORI(0x70);SYS(40)
            _MOVW(R21,'sysFn')
        RET()
        
    module(name='cons_bank.s',
           code=[ ('EXPORT', '_cons_save_current_bank'),
                  ('EXPORT', '_cons_restore_saved_bank'),
                  ('EXPORT', '_cons_set_bank'),
                  ('CODE', '_cons_set_bank', code_bank),
                  ('PLACE', '_cons_set_bank', 0x0200, 0x7fff) ] )

    
scope()

# Local Variables:
# mode: python
# indent-tabs-mode: ()
# End:
