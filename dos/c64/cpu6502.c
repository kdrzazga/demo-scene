#include "c64.h"

enum operation {
    OPERATION_JAM,
    OPERATION_ADC,
    OPERATION_AND,
    OPERATION_ASL,
    OPERATION_BCC,
    OPERATION_BCS,
    OPERATION_BEQ,
    OPERATION_BMI,
    OPERATION_BNE,
    OPERATION_BPL,
    OPERATION_BVC,
    OPERATION_BVS,
    OPERATION_BIT,
    OPERATION_BRK,
    OPERATION_CLC,
    OPERATION_CLD,
    OPERATION_CLI,
    OPERATION_CLV,
    OPERATION_CMP,
    OPERATION_CPX,
    OPERATION_CPY,
    OPERATION_DEC,
    OPERATION_DEX,
    OPERATION_DEY,
    OPERATION_EOR,
    OPERATION_INC,
    OPERATION_INX,
    OPERATION_INY,
    OPERATION_JMP,
    OPERATION_JSR,
    OPERATION_LDA,
    OPERATION_LDX,
    OPERATION_LDY,
    OPERATION_LSR,
    OPERATION_NOP,
    OPERATION_ORA,
    OPERATION_PHA,
    OPERATION_PHP,
    OPERATION_PLA,
    OPERATION_PLP,
    OPERATION_ROL,
    OPERATION_ROR,
    OPERATION_RTI,
    OPERATION_RTS,
    OPERATION_SBC,
    OPERATION_SEC,
    OPERATION_SED,
    OPERATION_SEI,
    OPERATION_STA,
    OPERATION_STX,
    OPERATION_STY,
    OPERATION_TAX,
    OPERATION_TAY,
    OPERATION_TSX,
    OPERATION_TXA,
    OPERATION_TXS,
    OPERATION_TYA,
};

enum addressing_mode {
    MODE_IMPLIED,
    MODE_ACCUMULATOR,
    MODE_IMMEDIATE,
    MODE_ZERO_PAGE,
    MODE_ZERO_PAGE_X,
    MODE_ZERO_PAGE_Y,
    MODE_ABSOLUTE,
    MODE_ABSOLUTE_X,
    MODE_ABSOLUTE_Y,
    MODE_INDIRECT,
    MODE_INDIRECT_X,
    MODE_INDIRECT_Y,
    MODE_RELATIVE,
};

static const byte opcode_operations[256] = {
    OPERATION_BRK, OPERATION_ORA, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ORA, OPERATION_ASL, OPERATION_JAM,
    OPERATION_PHP, OPERATION_ORA, OPERATION_ASL, OPERATION_JAM, OPERATION_JAM, OPERATION_ORA, OPERATION_ASL, OPERATION_JAM,
    OPERATION_BPL, OPERATION_ORA, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ORA, OPERATION_ASL, OPERATION_JAM,
    OPERATION_CLC, OPERATION_ORA, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ORA, OPERATION_ASL, OPERATION_JAM,
    OPERATION_JSR, OPERATION_AND, OPERATION_JAM, OPERATION_JAM, OPERATION_BIT, OPERATION_AND, OPERATION_ROL, OPERATION_JAM,
    OPERATION_PLP, OPERATION_AND, OPERATION_ROL, OPERATION_JAM, OPERATION_BIT, OPERATION_AND, OPERATION_ROL, OPERATION_JAM,
    OPERATION_BMI, OPERATION_AND, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_AND, OPERATION_ROL, OPERATION_JAM,
    OPERATION_SEC, OPERATION_AND, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_AND, OPERATION_ROL, OPERATION_JAM,
    OPERATION_RTI, OPERATION_EOR, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_EOR, OPERATION_LSR, OPERATION_JAM,
    OPERATION_PHA, OPERATION_EOR, OPERATION_LSR, OPERATION_JAM, OPERATION_JMP, OPERATION_EOR, OPERATION_LSR, OPERATION_JAM,
    OPERATION_BVC, OPERATION_EOR, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_EOR, OPERATION_LSR, OPERATION_JAM,
    OPERATION_CLI, OPERATION_EOR, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_EOR, OPERATION_LSR, OPERATION_JAM,
    OPERATION_RTS, OPERATION_ADC, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ADC, OPERATION_ROR, OPERATION_JAM,
    OPERATION_PLA, OPERATION_ADC, OPERATION_ROR, OPERATION_JAM, OPERATION_JMP, OPERATION_ADC, OPERATION_ROR, OPERATION_JAM,
    OPERATION_BVS, OPERATION_ADC, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ADC, OPERATION_ROR, OPERATION_JAM,
    OPERATION_SEI, OPERATION_ADC, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_ADC, OPERATION_ROR, OPERATION_JAM,
    OPERATION_JAM, OPERATION_STA, OPERATION_JAM, OPERATION_JAM, OPERATION_STY, OPERATION_STA, OPERATION_STX, OPERATION_JAM,
    OPERATION_DEY, OPERATION_JAM, OPERATION_TXA, OPERATION_JAM, OPERATION_STY, OPERATION_STA, OPERATION_STX, OPERATION_JAM,
    OPERATION_BCC, OPERATION_STA, OPERATION_JAM, OPERATION_JAM, OPERATION_STY, OPERATION_STA, OPERATION_STX, OPERATION_JAM,
    OPERATION_TYA, OPERATION_STA, OPERATION_TXS, OPERATION_JAM, OPERATION_JAM, OPERATION_STA, OPERATION_JAM, OPERATION_JAM,
    OPERATION_LDY, OPERATION_LDA, OPERATION_LDX, OPERATION_JAM, OPERATION_LDY, OPERATION_LDA, OPERATION_LDX, OPERATION_JAM,
    OPERATION_TAY, OPERATION_LDA, OPERATION_TAX, OPERATION_JAM, OPERATION_LDY, OPERATION_LDA, OPERATION_LDX, OPERATION_JAM,
    OPERATION_BCS, OPERATION_LDA, OPERATION_JAM, OPERATION_JAM, OPERATION_LDY, OPERATION_LDA, OPERATION_LDX, OPERATION_JAM,
    OPERATION_CLV, OPERATION_LDA, OPERATION_TSX, OPERATION_JAM, OPERATION_LDY, OPERATION_LDA, OPERATION_LDX, OPERATION_JAM,
    OPERATION_CPY, OPERATION_CMP, OPERATION_JAM, OPERATION_JAM, OPERATION_CPY, OPERATION_CMP, OPERATION_DEC, OPERATION_JAM,
    OPERATION_INY, OPERATION_CMP, OPERATION_DEX, OPERATION_JAM, OPERATION_CPY, OPERATION_CMP, OPERATION_DEC, OPERATION_JAM,
    OPERATION_BNE, OPERATION_CMP, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_CMP, OPERATION_DEC, OPERATION_JAM,
    OPERATION_CLD, OPERATION_CMP, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_CMP, OPERATION_DEC, OPERATION_JAM,
    OPERATION_CPX, OPERATION_SBC, OPERATION_JAM, OPERATION_JAM, OPERATION_CPX, OPERATION_SBC, OPERATION_INC, OPERATION_JAM,
    OPERATION_INX, OPERATION_SBC, OPERATION_NOP, OPERATION_JAM, OPERATION_CPX, OPERATION_SBC, OPERATION_INC, OPERATION_JAM,
    OPERATION_BEQ, OPERATION_SBC, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_SBC, OPERATION_INC, OPERATION_JAM,
    OPERATION_SED, OPERATION_SBC, OPERATION_JAM, OPERATION_JAM, OPERATION_JAM, OPERATION_SBC, OPERATION_INC, OPERATION_JAM,
};

static const byte opcode_modes[256] = {
    MODE_IMPLIED, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_ACCUMULATOR, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
    MODE_ABSOLUTE, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_ACCUMULATOR, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_ACCUMULATOR, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_ACCUMULATOR, MODE_IMPLIED, MODE_INDIRECT, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_Y, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_IMPLIED, MODE_IMPLIED,
    MODE_IMMEDIATE, MODE_INDIRECT_X, MODE_IMMEDIATE, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_Y, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_ABSOLUTE_Y, MODE_IMPLIED,
    MODE_IMMEDIATE, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
    MODE_IMMEDIATE, MODE_INDIRECT_X, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_ZERO_PAGE, MODE_IMPLIED,
    MODE_IMPLIED, MODE_IMMEDIATE, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_ABSOLUTE, MODE_IMPLIED,
    MODE_RELATIVE, MODE_INDIRECT_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ZERO_PAGE_X, MODE_ZERO_PAGE_X, MODE_IMPLIED,
    MODE_IMPLIED, MODE_ABSOLUTE_Y, MODE_IMPLIED, MODE_IMPLIED, MODE_IMPLIED, MODE_ABSOLUTE_X, MODE_ABSOLUTE_X, MODE_IMPLIED,
};

#define FLAG_CARRY 0x01
#define FLAG_ZERO 0x02
#define FLAG_INTERRUPT 0x04
#define FLAG_DECIMAL 0x08
#define FLAG_BREAK 0x10
#define FLAG_UNUSED 0x20
#define FLAG_OVERFLOW 0x40
#define FLAG_NEGATIVE 0x80
#define STACK_PAGE 0x0100
#define RETURN_SENTINEL 0x0000
#define RASTER_REGISTER 0xD012
#define KERNAL_CHROUT 0xFFD2
#define KERNAL_GETIN 0xFFE4
#define KERNAL_CLEAR_SCREEN 0xE544
#define KERNAL_SETMSG 0xFF90
#define KERNAL_SETLFS 0xFFBA
#define KERNAL_SETNAM 0xFFBD
#define KERNAL_LOAD 0xFFD5
#define FILE_NAME_LENGTH 0xB7
#define LOGICAL_FILE_NUMBER 0xB8
#define SECONDARY_ADDRESS 0xB9
#define DEVICE_NUMBER 0xBA
#define FILE_NAME_POINTER 0xBB
#define MAX_FILE_NAME_LENGTH 16
#define FILE_NOT_FOUND_ERROR 4
#define BIOS_TICKS_PER_10_SECONDS 182
#define SIMULATED_DISK_LOAD_SECONDS 6
#define SIMULATED_DISK_LOAD_TICKS (SIMULATED_DISK_LOAD_SECONDS * BIOS_TICKS_PER_10_SECONDS / 10)
#define SYS_REGISTER_A 780
#define SYS_REGISTER_X 781
#define SYS_REGISTER_Y 782
#define SYS_REGISTER_STATUS 783

static byte register_a;
static byte register_x;
static byte register_y;
static byte stack_pointer;
static byte status_flags;
static word program_counter;
static byte raster_line;
static int disk_loaded_before;
static unsigned last_disk_load_tick;

static byte read_byte(word address)
{
    if (address == RASTER_REGISTER)
        return raster_line++;
    return machine_peek(address);
}

static void write_byte(word address, byte value)
{
    machine_poke(address, value);
}

static byte fetch_byte(void)
{
    return read_byte(program_counter++);
}

static word fetch_word(void)
{
    word low = fetch_byte();
    return low | fetch_byte() << 8;
}

static word read_zero_page_word(byte address)
{
    return read_byte(address) | read_byte((byte)(address + 1)) << 8;
}

static void push_byte(byte value)
{
    write_byte(STACK_PAGE | stack_pointer--, value);
}

static byte pull_byte(void)
{
    return read_byte(STACK_PAGE | ++stack_pointer);
}

static void push_word(word value)
{
    push_byte(value >> 8);
    push_byte(value & 0xFF);
}

static word pull_word(void)
{
    word low = pull_byte();
    return low | pull_byte() << 8;
}

static void set_flag(byte flag, int enabled)
{
    if (enabled)
        status_flags |= flag;
    else
        status_flags &= ~flag;
}

static byte set_zero_negative(byte value)
{
    set_flag(FLAG_ZERO, value == 0);
    set_flag(FLAG_NEGATIVE, value & 0x80);
    return value;
}

static word operand_address(byte mode)
{
    word pointer;
    switch (mode) {
    case MODE_IMMEDIATE:
        return program_counter++;
    case MODE_ZERO_PAGE:
        return fetch_byte();
    case MODE_ZERO_PAGE_X:
        return (byte)(fetch_byte() + register_x);
    case MODE_ZERO_PAGE_Y:
        return (byte)(fetch_byte() + register_y);
    case MODE_ABSOLUTE:
        return fetch_word();
    case MODE_ABSOLUTE_X:
        return fetch_word() + register_x;
    case MODE_ABSOLUTE_Y:
        return fetch_word() + register_y;
    case MODE_INDIRECT:
        pointer = fetch_word();
        return read_byte(pointer) | read_byte((pointer & 0xFF00) | ((pointer + 1) & 0x00FF)) << 8;
    case MODE_INDIRECT_X:
        return read_zero_page_word((byte)(fetch_byte() + register_x));
    case MODE_INDIRECT_Y:
        return read_zero_page_word(fetch_byte()) + register_y;
    }
    return 0;
}

static void add_with_carry(byte value)
{
    unsigned sum = register_a + value + (status_flags & FLAG_CARRY);
    set_flag(FLAG_OVERFLOW, ~(register_a ^ value) & (register_a ^ sum) & 0x80);
    set_flag(FLAG_CARRY, sum > 0xFF);
    register_a = set_zero_negative((byte)sum);
}

static void compare(byte register_value, byte value)
{
    set_flag(FLAG_CARRY, register_value >= value);
    set_zero_negative((byte)(register_value - value));
}

static byte shift_or_rotate(byte operation, byte value)
{
    byte carry_in = status_flags & FLAG_CARRY;
    byte result;
    if (operation == OPERATION_ASL || operation == OPERATION_ROL) {
        result = value << 1;
        if (operation == OPERATION_ROL)
            result |= carry_in;
        set_flag(FLAG_CARRY, value & 0x80);
    } else {
        result = value >> 1;
        if (operation == OPERATION_ROR && carry_in)
            result |= 0x80;
        set_flag(FLAG_CARRY, value & 0x01);
    }
    return set_zero_negative(result);
}

static void branch_if(int condition)
{
    signed char offset = (signed char)fetch_byte();
    if (condition)
        program_counter += offset;
}

static void return_from_subroutine(void)
{
    program_counter = pull_word() + 1;
}

static void kernal_set_file(void)
{
    ram_write(LOGICAL_FILE_NUMBER, register_a);
    ram_write(DEVICE_NUMBER, register_x);
    ram_write(SECONDARY_ADDRESS, register_y);
}

static void kernal_set_name(void)
{
    ram_write(FILE_NAME_LENGTH, register_a);
    ram_write(FILE_NAME_POINTER, register_x);
    ram_write(FILE_NAME_POINTER + 1, register_y);
}

static int disk_still_loading(void)
{
    unsigned now = timer_ticks();
    return disk_loaded_before && now >= last_disk_load_tick && now - last_disk_load_tick < SIMULATED_DISK_LOAD_TICKS;
}

static int load_named_file(void)
{
    byte name[MAX_FILE_NAME_LENGTH];
    int name_length = ram_read(FILE_NAME_LENGTH);
    word name_address = ram_read(FILE_NAME_POINTER) | ram_read(FILE_NAME_POINTER + 1) << 8;
    unsigned end_address;
    int index;
    if (name_length > MAX_FILE_NAME_LENGTH)
        return 0;
    for (index = 0; index < name_length; index++)
        name[index] = read_byte(name_address + index);
    if (!basic_load_file(name, name_length, ram_read(SECONDARY_ADDRESS) != 0,
                         register_x | register_y << 8, &end_address))
        return 0;
    register_x = end_address & 0xFF;
    register_y = end_address >> 8;
    return 1;
}

static void kernal_load(void)
{
    int loaded = load_named_file();
    set_flag(FLAG_CARRY, !loaded);
    if (!loaded)
        register_a = FILE_NOT_FOUND_ERROR;
    disk_loaded_before = 1;
    last_disk_load_tick = timer_ticks();
}

static int run_kernal_routine(void)
{
    switch (program_counter) {
    case KERNAL_CHROUT:
        screen_put(register_a);
        break;
    case KERNAL_GETIN:
        register_a = set_zero_negative(editor_take_key());
        break;
    case KERNAL_CLEAR_SCREEN:
        screen_put(PETSCII_CLEAR);
        break;
    case KERNAL_SETMSG:
        break;
    case KERNAL_SETLFS:
        kernal_set_file();
        break;
    case KERNAL_SETNAM:
        kernal_set_name();
        break;
    case KERNAL_LOAD:
        if (disk_still_loading())
            return 1;
        kernal_load();
        break;
    default:
        return 0;
    }
    return_from_subroutine();
    return 1;
}

static void store_sys_registers(void)
{
    machine_poke(SYS_REGISTER_A, register_a);
    machine_poke(SYS_REGISTER_X, register_x);
    machine_poke(SYS_REGISTER_Y, register_y);
    machine_poke(SYS_REGISTER_STATUS, status_flags);
}

void cpu_call(unsigned address)
{
    register_a = ram_read(SYS_REGISTER_A);
    register_x = ram_read(SYS_REGISTER_X);
    register_y = ram_read(SYS_REGISTER_Y);
    status_flags = ram_read(SYS_REGISTER_STATUS) | FLAG_UNUSED;
    stack_pointer = 0xFF;
    push_word(RETURN_SENTINEL - 1);
    program_counter = address;
}

static int execute_instruction(void)
{
    byte opcode;
    byte operation;
    byte mode;
    word address = 0;
    byte value;
    if (run_kernal_routine())
        return program_counter != RETURN_SENTINEL;
    opcode = fetch_byte();
    operation = opcode_operations[opcode];
    mode = opcode_modes[opcode];
    if (mode != MODE_IMPLIED && mode != MODE_ACCUMULATOR && mode != MODE_RELATIVE)
        address = operand_address(mode);
    switch (operation) {
    case OPERATION_LDA:
        register_a = set_zero_negative(read_byte(address));
        break;
    case OPERATION_LDX:
        register_x = set_zero_negative(read_byte(address));
        break;
    case OPERATION_LDY:
        register_y = set_zero_negative(read_byte(address));
        break;
    case OPERATION_STA:
        write_byte(address, register_a);
        break;
    case OPERATION_STX:
        write_byte(address, register_x);
        break;
    case OPERATION_STY:
        write_byte(address, register_y);
        break;
    case OPERATION_ADC:
        add_with_carry(read_byte(address));
        break;
    case OPERATION_SBC:
        add_with_carry(read_byte(address) ^ 0xFF);
        break;
    case OPERATION_AND:
        register_a = set_zero_negative(register_a & read_byte(address));
        break;
    case OPERATION_ORA:
        register_a = set_zero_negative(register_a | read_byte(address));
        break;
    case OPERATION_EOR:
        register_a = set_zero_negative(register_a ^ read_byte(address));
        break;
    case OPERATION_CMP:
        compare(register_a, read_byte(address));
        break;
    case OPERATION_CPX:
        compare(register_x, read_byte(address));
        break;
    case OPERATION_CPY:
        compare(register_y, read_byte(address));
        break;
    case OPERATION_BIT:
        value = read_byte(address);
        set_flag(FLAG_ZERO, !(register_a & value));
        set_flag(FLAG_OVERFLOW, value & 0x40);
        set_flag(FLAG_NEGATIVE, value & 0x80);
        break;
    case OPERATION_ASL:
    case OPERATION_LSR:
    case OPERATION_ROL:
    case OPERATION_ROR:
        if (mode == MODE_ACCUMULATOR)
            register_a = shift_or_rotate(operation, register_a);
        else
            write_byte(address, shift_or_rotate(operation, read_byte(address)));
        break;
    case OPERATION_INC:
        write_byte(address, set_zero_negative(read_byte(address) + 1));
        break;
    case OPERATION_DEC:
        write_byte(address, set_zero_negative(read_byte(address) - 1));
        break;
    case OPERATION_INX:
        register_x = set_zero_negative(register_x + 1);
        break;
    case OPERATION_INY:
        register_y = set_zero_negative(register_y + 1);
        break;
    case OPERATION_DEX:
        register_x = set_zero_negative(register_x - 1);
        break;
    case OPERATION_DEY:
        register_y = set_zero_negative(register_y - 1);
        break;
    case OPERATION_TAX:
        register_x = set_zero_negative(register_a);
        break;
    case OPERATION_TAY:
        register_y = set_zero_negative(register_a);
        break;
    case OPERATION_TXA:
        register_a = set_zero_negative(register_x);
        break;
    case OPERATION_TYA:
        register_a = set_zero_negative(register_y);
        break;
    case OPERATION_TSX:
        register_x = set_zero_negative(stack_pointer);
        break;
    case OPERATION_TXS:
        stack_pointer = register_x;
        break;
    case OPERATION_PHA:
        push_byte(register_a);
        break;
    case OPERATION_PHP:
        push_byte(status_flags | FLAG_BREAK | FLAG_UNUSED);
        break;
    case OPERATION_PLA:
        register_a = set_zero_negative(pull_byte());
        break;
    case OPERATION_PLP:
        status_flags = (pull_byte() & ~FLAG_BREAK) | FLAG_UNUSED;
        break;
    case OPERATION_BCC:
        branch_if(!(status_flags & FLAG_CARRY));
        break;
    case OPERATION_BCS:
        branch_if(status_flags & FLAG_CARRY);
        break;
    case OPERATION_BNE:
        branch_if(!(status_flags & FLAG_ZERO));
        break;
    case OPERATION_BEQ:
        branch_if(status_flags & FLAG_ZERO);
        break;
    case OPERATION_BPL:
        branch_if(!(status_flags & FLAG_NEGATIVE));
        break;
    case OPERATION_BMI:
        branch_if(status_flags & FLAG_NEGATIVE);
        break;
    case OPERATION_BVC:
        branch_if(!(status_flags & FLAG_OVERFLOW));
        break;
    case OPERATION_BVS:
        branch_if(status_flags & FLAG_OVERFLOW);
        break;
    case OPERATION_JMP:
        program_counter = address;
        break;
    case OPERATION_JSR:
        push_word(program_counter - 1);
        program_counter = address;
        break;
    case OPERATION_RTS:
        return_from_subroutine();
        return program_counter != RETURN_SENTINEL;
    case OPERATION_RTI:
        status_flags = (pull_byte() & ~FLAG_BREAK) | FLAG_UNUSED;
        program_counter = pull_word();
        break;
    case OPERATION_CLC:
        set_flag(FLAG_CARRY, 0);
        break;
    case OPERATION_SEC:
        set_flag(FLAG_CARRY, 1);
        break;
    case OPERATION_CLI:
        set_flag(FLAG_INTERRUPT, 0);
        break;
    case OPERATION_SEI:
        set_flag(FLAG_INTERRUPT, 1);
        break;
    case OPERATION_CLD:
        set_flag(FLAG_DECIMAL, 0);
        break;
    case OPERATION_SED:
        set_flag(FLAG_DECIMAL, 1);
        break;
    case OPERATION_CLV:
        set_flag(FLAG_OVERFLOW, 0);
        break;
    case OPERATION_NOP:
        break;
    default:
        return 0;
    }
    return 1;
}

int cpu_run(unsigned instruction_budget)
{
    while (instruction_budget--) {
        if (!execute_instruction()) {
            store_sys_registers();
            return 1;
        }
    }
    return 0;
}
