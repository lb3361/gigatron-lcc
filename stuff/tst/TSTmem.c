#include <stdio.h>
#include <string.h>
#include <gigatron/sys.h>
#include <gigatron/libc.h>
#include <gigatron/console.h>


char has_expander;
int  ctrlmask;
int  memsize;

#define videoModeB (*(char*)0xa)
#define hSysArgs4  (*(char*)(0x8000u+(unsigned)&sysArgs4))

#define VERBOSE 1


void probe_ram()
{
	ctrlmask = _membank_ctrlmask();
	has_expander = (ctrlBits_v5 != 0) && (ctrlmask != 0xff);

	// double check expander (reset memory detection bug)
	if (has_expander) {
		SYS_ExpanderControl(0x3c);    // set bank 0
		hSysArgs4 = sysArgs4 ^ 0xaa;
		if (hSysArgs4 != sysArgs4)
			has_expander = 0;
		hSysArgs4 = sysArgs4 ^ 0xaa;
		SYS_ExpanderControl(0x7c);    // back to default
	}
	
	memsize = (memSize) ? memSize/4 : 64;
	if (has_expander) {
		int r;
		memsize = 32;
		for (r = 0x10; (char)r; r <<= 1)
			if (! (ctrlmask & r))
				memsize *= 2;
	}
}


#define blksize 64

void fill_upper(char seed, int bank)
{
	register unsigned int i;
	for (i=0x8000; i!=0; i += blksize) {
		register char v = seed ^ (i >> 4) ^ bank;
		memset((char*)i, v, blksize);
	}
}

void test_upper(char seed,  int bank)
{
	register unsigned int i, j;
	for (i=0x8000; i!=0; i += blksize) { // too slow
		register char v = seed ^ (i >> 4) ^ bank;
		register char *p = (char*)i;
		for (j=blksize; j; j--,p++)
			if (*p != v)
				cprintf("\n\t[err %04x @bank%d] ", p, bank);
	}
}

void set_bank(char bank)
{
	int code = 0x3c ^ ((bank & 0x3) << 6) ^ ((bank & 0xc) << 2);
#if has_SYS_Bank()
	SYS_Bank(code);
#else
	if (has_expander) {
		code = ((ctrlBits_v5 ^ code) & ctrlmask) ^ code;
		SYS_ExpanderControl(code);
	}
#endif
}


void test(int seed)
{
	register int bank;
	cprintf("- Not testing bank 0");
	if (memsize > 32) {
		cprintf("\n- Filling bank:    ");
		for (bank = 1;  (bank << 5) < memsize; bank++) { 
			cprintf("\b\b\b\b%4d", bank);
			set_bank(bank);
			fill_upper(seed, bank);
		}
		cprintf("\n- Testing bank:    ");
		for (bank = 1;  (bank << 5) < memsize; bank++) { 
			cprintf("\b\b\b\b%4d", bank);
			set_bank(bank);
			test_upper(seed, bank);
		}
	}		
	cprintf("\n", bank);
}

int main()
{
	probe_ram();
	cprintf("Expansion  : %s\n", (has_expander) ? "yes" : "no");
	cprintf("Memory size: %dK\n\n", memsize);
	test(0xaa);
	test(0x55);
	cprintf("Done\n");
	return 0;
}
