#include "c64.h"

const char disk_header[] = "\x12\"C64 EMU DISK    \" 00 2A";

static const char *const sprites_program[] = {
    "10 PRINT CHR$(147);\"8 SPRITES\"",
    "20 FOR I=0 TO 62:POKE 832+I,255:NEXT",
    "30 FOR I=0 TO 7",
    "40 POKE 2040+I,13",
    "50 C=I+1:IF C=6 THEN C=13",
    "60 POKE 53287+I,C",
    "70 POKE 53248+I*2,60+(I-I/4*4)*60",
    "80 POKE 53249+I*2,90+I/4*60",
    "90 NEXT",
    "100 POKE 53269,255",
    0
};

const DiskFile disk_files[] = {
    {"SPRITES", sprites_program}
};

const int disk_file_count = sizeof disk_files / sizeof disk_files[0];
