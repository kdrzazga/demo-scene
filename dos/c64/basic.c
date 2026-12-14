#include "c64.h"

#define PROGRAM_CAPACITY 20480
#define LINE_HEADER_SIZE 3
#define NO_LINE 0xFFFFFFFFu
#define MAX_LINE_NUMBER 63999
#define STRING_CAPACITY 80
#define NUMERIC_VARIABLE_CAPACITY 64
#define STRING_VARIABLE_CAPACITY 32
#define FOR_STACK_CAPACITY 10
#define ARRAY_CAPACITY 16
#define ARRAY_DIMENSION_CAPACITY 3
#define DEFAULT_ARRAY_BOUND 10
#define NUMBER_ELEMENT_BYTES 4
#define INTEGER_ELEMENT_BYTES 2
#define ARRAY_AREA_END 0xA000
#define PROGRAM_END_MARKER_BYTES 2
#define INTEGER_NAME_FLAG 0x80
#define SMALLEST_INTEGER -32768L
#define LARGEST_INTEGER 32767L
#define INPUT_VARIABLE_CAPACITY 8
#define PRINT_ZONE_WIDTH 10
#define STOP_CHECK_INTERVAL 8
#define MAX_POKE_ADDRESS 65535
#define MAX_BYTE 255
#define SPACE ' '
#define QUOTE '"'
#define TAPE_DEVICE 1
#define DISK_DEVICE 8
#define DISK_BLOCKS 664
#define BLOCK_DATA_BYTES 254
#define PROGRAM_LINK_BYTES 2
#define LINE_OVERHEAD_BYTES 5
#define DIRECTORY_NAME_WIDTH 16
#define DIRECTORY_BLOCK_WIDTH 4
#define NO_DISK_FILE 0xFFFFFFFFu
#define BASIC_START 0x0801
#define BINARY_HEADER_BYTES 3
#define LOAD_ADDRESS_BYTES 2
#define MAX_ADDRESS 65535
#define CPU_INSTRUCTIONS_PER_CHECK 2000
#define PIT_CLOCKS_PER_SECOND 1193182u
#define FOR_ITERATIONS_PER_SECOND 500u
#define FOR_ITERATION_CLOCKS (PIT_CLOCKS_PER_SECOND / FOR_ITERATIONS_PER_SECOND)
#define FRAMES_PER_SECOND 50u
#define TICKS_PER_HOUR 65543u
#define TICKS_PER_DAY 1573040u
#define SECONDS_PER_HOUR 3600u
#define SECONDS_PER_MINUTE 60u
#define HOURS_PER_DAY 24u
#define TIME_TEXT_LENGTH 6
#define DATE_BCD_BYTES 4
#define DATE_TEXT_LENGTH 8
#define RANDOM_MULTIPLIER 1103515245ul
#define RANDOM_INCREMENT 12345ul
#define RANDOM_OUTPUT_SHIFT 8
#define FRAME_CLOCKS (PIT_CLOCKS_PER_SECOND / FRAMES_PER_SECOND)

#define RELATION_LESS 1
#define RELATION_EQUAL 2
#define RELATION_GREATER 4

enum token {
    TOKEN_END = 0x80,
    TOKEN_FOR = 0x81,
    TOKEN_NEXT = 0x82,
    TOKEN_DATA = 0x83,
    TOKEN_INPUT = 0x85,
    TOKEN_DIM = 0x86,
    TOKEN_READ = 0x87,
    TOKEN_LET = 0x88,
    TOKEN_GOTO = 0x89,
    TOKEN_RUN = 0x8A,
    TOKEN_IF = 0x8B,
    TOKEN_RESTORE = 0x8C,
    TOKEN_GOSUB = 0x8D,
    TOKEN_RETURN = 0x8E,
    TOKEN_REM = 0x8F,
    TOKEN_LOAD = 0x93,
    TOKEN_SAVE = 0x94,
    TOKEN_POKE = 0x97,
    TOKEN_PRINT = 0x99,
    TOKEN_SYS = 0x9E,
    TOKEN_LIST = 0x9B,
    TOKEN_CLR = 0x9C,
    TOKEN_GET = 0xA1,
    TOKEN_NEW = 0xA2,
    TOKEN_TO = 0xA4,
    TOKEN_THEN = 0xA7,
    TOKEN_STEP = 0xA9,
    TOKEN_PEEK = 0xC2,
    TOKEN_RND = 0xBB,
    TOKEN_VAL = 0xC5,
    TOKEN_CHR = 0xC7,
    TOKEN_LEFT = 0xC8,
    TOKEN_RIGHT = 0xC9,
    TOKEN_MID = 0xCA
};

typedef struct {
    const char *text;
    byte token;
} Keyword;

typedef struct {
    int is_string;
    long number;
    int length;
    byte text[STRING_CAPACITY];
} Value;

typedef struct {
    byte name[2];
    long value;
} NumericVariable;

typedef struct {
    byte name[2];
    int length;
    byte text[STRING_CAPACITY];
} StringVariable;

typedef struct {
    int is_string;
    int is_integer;
    int is_element;
    int index;
    unsigned address;
} VariableReference;

typedef struct {
    byte name[2];
    byte dimension_count;
    word bounds[ARRAY_DIMENSION_CAPACITY];
    unsigned address;
} Array;

typedef struct {
    int variable;
    long limit;
    long step;
    unsigned line;
    const byte *position;
} ForFrame;

static const Keyword keywords[] = {
    {"END", TOKEN_END}, {"FOR", TOKEN_FOR}, {"NEXT", TOKEN_NEXT}, {"INPUT", TOKEN_INPUT},
    {"LET", TOKEN_LET}, {"GOTO", TOKEN_GOTO}, {"RUN", TOKEN_RUN}, {"IF", TOKEN_IF},
    {"GOSUB", TOKEN_GOSUB}, {"RETURN", TOKEN_RETURN}, {"REM", TOKEN_REM}, {"LOAD", TOKEN_LOAD},
    {"SAVE", TOKEN_SAVE}, {"POKE", TOKEN_POKE}, {"PRINT", TOKEN_PRINT}, {"LIST", TOKEN_LIST},
    {"CLR", TOKEN_CLR}, {"NEW", TOKEN_NEW}, {"TO", TOKEN_TO}, {"THEN", TOKEN_THEN},
    {"STEP", TOKEN_STEP}, {"PEEK", TOKEN_PEEK}, {"CHR$", TOKEN_CHR}, {"VAL", TOKEN_VAL}, {"RND", TOKEN_RND}, {"LEFT$", TOKEN_LEFT}, {"RIGHT$", TOKEN_RIGHT}, {"MID$", TOKEN_MID}, {"SYS", TOKEN_SYS},
    {"READ", TOKEN_READ}, {"DATA", TOKEN_DATA}, {"RESTORE", TOKEN_RESTORE},
    {"DIM", TOKEN_DIM}, {"GET", TOKEN_GET}
};

#define KEYWORD_COUNT (sizeof keywords / sizeof keywords[0])

static const char ERROR_SYNTAX[] = "SYNTAX  ERROR";
static const char ERROR_NOT_IMPLEMENTED[] = "NOT IMPLEMENTED YET ERROR";
static const char ERROR_UNDEFINED_STATEMENT[] = "UNDEF'D STATEMENT  ERROR";
static const char ERROR_NEXT_WITHOUT_FOR[] = "NEXT WITHOUT FOR  ERROR";
static const char ERROR_TYPE_MISMATCH[] = "TYPE MISMATCH  ERROR";
static const char ERROR_DIVISION_BY_ZERO[] = "DIVISION BY ZERO  ERROR";
static const char ERROR_ILLEGAL_QUANTITY[] = "ILLEGAL QUANTITY  ERROR";
static const char ERROR_OUT_OF_DATA[] = "OUT OF DATA  ERROR";
static const char ERROR_OUT_OF_MEMORY[] = "OUT OF MEMORY  ERROR";
static const char ERROR_BAD_SUBSCRIPT[] = "BAD SUBSCRIPT  ERROR";
static const char ERROR_REDIMENSIONED_ARRAY[] = "REDIM'D ARRAY  ERROR";
static const char ERROR_STRING_TOO_LONG[] = "STRING TOO LONG  ERROR";
static const char ERROR_FILE_NOT_FOUND[] = "FILE NOT FOUND  ERROR";
static const char ERROR_DEVICE_NOT_PRESENT[] = "DEVICE NOT PRESENT  ERROR";
static const char ERROR_MISSING_FILE_NAME[] = "MISSING FILE NAME  ERROR";

static byte program[PROGRAM_CAPACITY];
static unsigned program_size;
static NumericVariable numeric_variables[NUMERIC_VARIABLE_CAPACITY];
static Array arrays[ARRAY_CAPACITY];
static int array_count;
static unsigned array_top;
static unsigned loaded_program_end;
static int numeric_variable_count;
static StringVariable string_variables[STRING_VARIABLE_CAPACITY];
static int string_variable_count;
static ForFrame for_stack[FOR_STACK_CAPACITY];
static int for_depth;
static unsigned iteration_started;
static unsigned frame_started;
static unsigned clock_origin_ticks;
static unsigned long random_state;
static byte entered_line[LINE_CAPACITY];
static byte direct_line[LINE_CAPACITY];
static byte stored_text[LINE_CAPACITY];
static byte input_line[LINE_CAPACITY];
static jmp_buf error_trap;
static const char *pending_error;
static unsigned current_line;
static const byte *text_position;
static int program_running;
static int jump_pending;
static int end_requested;
static int statements_since_stop_check;
static int stop_key_taken;
static unsigned data_line;
static const byte *data_item;
static const byte *data_search;

static void evaluate(Value *result);
static long evaluate_number(void);
static void execute_statement(void);
static void statement_sys(void);

static void raise_error(const char *message)
{
    pending_error = message;
    longjmp(error_trap, 1);
}

static int is_digit(byte character)
{
    return character >= '0' && character <= '9';
}

static int is_letter(byte character)
{
    return character >= 'A' && character <= 'Z';
}

static int is_name_character(byte character)
{
    return is_letter(character) || is_digit(character);
}

static void skip_spaces(void)
{
    while (*text_position == SPACE)
        text_position++;
}

static byte peek_character(void)
{
    skip_spaces();
    return *text_position;
}

static int accept(byte expected)
{
    if (peek_character() != expected)
        return 0;
    text_position++;
    return 1;
}

static void expect(byte expected)
{
    if (!accept(expected))
        raise_error(ERROR_SYNTAX);
}

static int at_statement_end(void)
{
    byte character = peek_character();
    return character == 0 || character == ':';
}

static void skip_rest_of_line(void)
{
    while (*text_position)
        text_position++;
}

static int format_decimal(unsigned long magnitude, char *text)
{
    char digits[12];
    int count = 0;
    int index;
    do {
        digits[count++] = '0' + magnitude % 10;
        magnitude /= 10;
    } while (magnitude);
    for (index = 0; index < count; index++)
        text[index] = digits[count - 1 - index];
    text[count] = 0;
    return count;
}

static void print_decimal(unsigned long magnitude)
{
    char text[12];
    format_decimal(magnitude, text);
    screen_print(text);
}

static void print_number(long number)
{
    if (number < 0) {
        screen_put('-');
        print_decimal((unsigned long)-number);
    } else {
        screen_put(SPACE);
        print_decimal((unsigned long)number);
    }
    screen_put(SPACE);
}

static void print_ready(void)
{
    screen_print("READY.");
    screen_put(PETSCII_RETURN);
}

static word line_number_at(unsigned offset)
{
    return program[offset] | program[offset + 1] << 8;
}

static unsigned line_record_size(unsigned offset)
{
    return LINE_HEADER_SIZE + program[offset + 2] + 1;
}

static unsigned next_line(unsigned offset)
{
    return offset + line_record_size(offset);
}

static const byte *line_text(unsigned offset)
{
    return program + offset + LINE_HEADER_SIZE;
}

static unsigned find_line_at_or_after(unsigned number)
{
    unsigned offset = 0;
    while (offset < program_size && line_number_at(offset) < number)
        offset = next_line(offset);
    return offset;
}

static unsigned find_line(unsigned number)
{
    unsigned offset = find_line_at_or_after(number);
    if (offset < program_size && line_number_at(offset) == number)
        return offset;
    return NO_LINE;
}

static void restore_data(void)
{
    data_line = 0;
    data_item = 0;
    data_search = 0;
}

static void clear_variables(void)
{
    numeric_variable_count = 0;
    string_variable_count = 0;
    for_depth = 0;
    array_count = 0;
    restore_data();
}

static void write_line_record(unsigned offset, unsigned number, const byte *text, unsigned length)
{
    unsigned record_size = LINE_HEADER_SIZE + length + 1;
    if (program_size + record_size > PROGRAM_CAPACITY)
        raise_error(ERROR_OUT_OF_MEMORY);
    memmove(program + offset + record_size, program + offset, program_size - offset);
    program[offset] = number & 0xFF;
    program[offset + 1] = number >> 8;
    program[offset + 2] = length;
    memcpy(program + offset + LINE_HEADER_SIZE, text, length + 1);
    program_size += record_size;
}

static void append_line(unsigned number, const byte *text)
{
    write_line_record(program_size, number, text, string_length((const char *)text));
}

static void store_line(unsigned number, const byte *text)
{
    unsigned length = string_length((const char *)text);
    unsigned offset = find_line_at_or_after(number);
    if (offset < program_size && line_number_at(offset) == number) {
        unsigned old_size = line_record_size(offset);
        memmove(program + offset, program + offset + old_size, program_size - offset - old_size);
        program_size -= old_size;
    }
    clear_variables();
    if (length == 0)
        return;
    write_line_record(offset, number, text, length);
}

static int match_keyword(const byte *source)
{
    unsigned index;
    for (index = 0; index < KEYWORD_COUNT; index++) {
        const char *text = keywords[index].text;
        unsigned length = 0;
        while (text[length] && source[length] == (byte)text[length])
            length++;
        if (!text[length])
            return index;
    }
    return -1;
}

static const char *keyword_text(byte token)
{
    unsigned index;
    for (index = 0; index < KEYWORD_COUNT; index++)
        if (keywords[index].token == token)
            return keywords[index].text;
    return 0;
}

static void tokenize(const byte *source, byte *destination)
{
    int in_quotes = 0;
    int in_remark = 0;
    int in_data = 0;
    while (*source) {
        byte character = *source;
        int keyword;
        if (in_remark) {
            *destination++ = *source++;
            continue;
        }
        if (in_data && !in_quotes && character == ':')
            in_data = 0;
        if (character == QUOTE)
            in_quotes = !in_quotes;
        if (in_quotes || character == QUOTE || in_data) {
            *destination++ = *source++;
            continue;
        }
        if (character == '?') {
            *destination++ = TOKEN_PRINT;
            source++;
            continue;
        }
        keyword = match_keyword(source);
        if (keyword < 0) {
            *destination++ = *source++;
            continue;
        }
        *destination++ = keywords[keyword].token;
        source += string_length(keywords[keyword].text);
        if (keywords[keyword].token == TOKEN_REM)
            in_remark = 1;
        if (keywords[keyword].token == TOKEN_DATA)
            in_data = 1;
    }
    *destination = 0;
}

static int find_numeric_variable(const byte *name)
{
    int index;
    for (index = 0; index < numeric_variable_count; index++)
        if (numeric_variables[index].name[0] == name[0] && numeric_variables[index].name[1] == name[1])
            return index;
    if (numeric_variable_count == NUMERIC_VARIABLE_CAPACITY)
        raise_error(ERROR_OUT_OF_MEMORY);
    numeric_variables[index].name[0] = name[0];
    numeric_variables[index].name[1] = name[1];
    numeric_variables[index].value = 0;
    return numeric_variable_count++;
}

static int find_string_variable(const byte *name)
{
    int index;
    for (index = 0; index < string_variable_count; index++)
        if (string_variables[index].name[0] == name[0] && string_variables[index].name[1] == name[1])
            return index;
    if (string_variable_count == STRING_VARIABLE_CAPACITY)
        raise_error(ERROR_OUT_OF_MEMORY);
    string_variables[index].name[0] = name[0];
    string_variables[index].name[1] = name[1];
    string_variables[index].length = 0;
    return string_variable_count++;
}

static void parse_variable_name(byte *name)
{
    name[0] = *text_position++;
    name[1] = 0;
    if (is_name_character(*text_position))
        name[1] = *text_position++;
    while (is_name_character(*text_position))
        text_position++;
}

static int parse_subscripts(long *subscripts)
{
    int count = 0;
    do {
        if (count == ARRAY_DIMENSION_CAPACITY)
            raise_error(ERROR_BAD_SUBSCRIPT);
        subscripts[count++] = evaluate_number();
    } while (accept(','));
    expect(')');
    return count;
}

static int find_array(const byte *name)
{
    int index;
    for (index = 0; index < array_count; index++)
        if (arrays[index].name[0] == name[0] && arrays[index].name[1] == name[1])
            return index;
    return -1;
}

static unsigned element_bytes(const byte *name)
{
    return name[0] & INTEGER_NAME_FLAG ? INTEGER_ELEMENT_BYTES : NUMBER_ELEMENT_BYTES;
}

static unsigned array_area_start(void)
{
    unsigned after_program = BASIC_START + program_size + PROGRAM_END_MARKER_BYTES;
    return loaded_program_end > after_program ? loaded_program_end : after_program;
}

static int create_array(const byte *name, int dimension_count, const word *bounds)
{
    Array *array;
    unsigned long bytes = element_bytes(name);
    unsigned address;
    int dimension;
    if (array_count == ARRAY_CAPACITY)
        raise_error(ERROR_OUT_OF_MEMORY);
    if (array_count == 0)
        array_top = array_area_start();
    for (dimension = 0; dimension < dimension_count; dimension++)
        bytes *= bounds[dimension] + 1ul;
    if (bytes > ARRAY_AREA_END - array_top)
        raise_error(ERROR_OUT_OF_MEMORY);
    array = &arrays[array_count];
    array->name[0] = name[0];
    array->name[1] = name[1];
    array->dimension_count = dimension_count;
    for (dimension = 0; dimension < dimension_count; dimension++)
        array->bounds[dimension] = bounds[dimension];
    array->address = array_top;
    for (address = array_top; address < array_top + bytes; address++)
        ram_write(address, 0);
    array_top += bytes;
    return array_count++;
}

static void locate_array_element(byte *name, VariableReference *reference)
{
    long subscripts[ARRAY_DIMENSION_CAPACITY];
    word default_bounds[ARRAY_DIMENSION_CAPACITY];
    int count = parse_subscripts(subscripts);
    int index = find_array(name);
    unsigned long offset = 0;
    Array *array;
    int dimension;
    if (reference->is_string)
        raise_error(ERROR_NOT_IMPLEMENTED);
    if (index < 0) {
        for (dimension = 0; dimension < count; dimension++)
            default_bounds[dimension] = DEFAULT_ARRAY_BOUND;
        index = create_array(name, count, default_bounds);
    }
    array = &arrays[index];
    if (count != array->dimension_count)
        raise_error(ERROR_BAD_SUBSCRIPT);
    for (dimension = count - 1; dimension >= 0; dimension--) {
        if (subscripts[dimension] < 0 || subscripts[dimension] > array->bounds[dimension])
            raise_error(ERROR_BAD_SUBSCRIPT);
        offset = offset * (array->bounds[dimension] + 1ul) + subscripts[dimension];
    }
    reference->is_element = 1;
    reference->address = array->address + offset * element_bytes(name);
}

static int parse_variable(VariableReference *reference)
{
    byte name[2];
    if (!is_letter(peek_character()))
        return 0;
    parse_variable_name(name);
    reference->is_string = 0;
    reference->is_integer = 0;
    reference->is_element = 0;
    if (*text_position == '$') {
        text_position++;
        reference->is_string = 1;
    } else if (*text_position == '%') {
        text_position++;
        reference->is_integer = 1;
        name[0] |= INTEGER_NAME_FLAG;
    }
    if (*text_position == '(') {
        text_position++;
        locate_array_element(name, reference);
    } else if (reference->is_string) {
        reference->index = find_string_variable(name);
    } else {
        reference->index = find_numeric_variable(name);
    }
    return 1;
}

static void statement_dim(void)
{
    do {
        byte name[2];
        long subscripts[ARRAY_DIMENSION_CAPACITY];
        word bounds[ARRAY_DIMENSION_CAPACITY];
        int count;
        int dimension;
        if (!is_letter(peek_character()))
            raise_error(ERROR_SYNTAX);
        parse_variable_name(name);
        if (*text_position == '$')
            raise_error(ERROR_NOT_IMPLEMENTED);
        if (*text_position == '%') {
            text_position++;
            name[0] |= INTEGER_NAME_FLAG;
        }
        if (*text_position != '(')
            raise_error(ERROR_SYNTAX);
        text_position++;
        count = parse_subscripts(subscripts);
        if (find_array(name) >= 0)
            raise_error(ERROR_REDIMENSIONED_ARRAY);
        for (dimension = 0; dimension < count; dimension++) {
            if (subscripts[dimension] < 0 || subscripts[dimension] > LARGEST_INTEGER)
                raise_error(ERROR_ILLEGAL_QUANTITY);
            bounds[dimension] = (word)subscripts[dimension];
        }
        create_array(name, count, bounds);
    } while (accept(','));
}

static void set_number(Value *value, long number)
{
    value->is_string = 0;
    value->number = number;
}

static void set_string(Value *value, const byte *text, int length)
{
    if (length > STRING_CAPACITY)
        raise_error(ERROR_STRING_TOO_LONG);
    value->is_string = 1;
    value->length = length;
    memcpy(value->text, text, length);
}

static int is_time_variable(const VariableReference *reference)
{
    const byte *name;
    if (!reference->is_string)
        return 0;
    name = string_variables[reference->index].name;
    return name[0] == 'T' && name[1] == 'I';
}

static int is_date_variable(const VariableReference *reference)
{
    const byte *name;
    if (!reference->is_string)
        return 0;
    name = string_variables[reference->index].name;
    return name[0] == 'D' && name[1] == 'A';
}

static void load_date(Value *value)
{
    byte date_bcd[DATE_BCD_BYTES];
    byte text[DATE_TEXT_LENGTH];
    int index;
    if (!bios_read_date(date_bcd)) {
        set_string(value, text, 0);
        return;
    }
    for (index = 0; index < DATE_BCD_BYTES; index++) {
        text[index * 2] = '0' + (date_bcd[index] >> 4);
        text[index * 2 + 1] = '0' + (date_bcd[index] & 0x0F);
    }
    set_string(value, text, DATE_TEXT_LENGTH);
}

static unsigned ticks_since_clock_origin(void)
{
    unsigned now = timer_ticks();
    if (now < clock_origin_ticks)
        now += TICKS_PER_DAY;
    return now - clock_origin_ticks;
}

static unsigned seconds_since_clock_origin(void)
{
    unsigned ticks = ticks_since_clock_origin();
    return ticks / TICKS_PER_HOUR * SECONDS_PER_HOUR + ticks % TICKS_PER_HOUR * SECONDS_PER_HOUR / TICKS_PER_HOUR;
}

static void put_two_digits(byte *text, unsigned number)
{
    text[0] = '0' + number / 10;
    text[1] = '0' + number % 10;
}

static void load_time(Value *value)
{
    byte text[TIME_TEXT_LENGTH];
    unsigned seconds = seconds_since_clock_origin();
    put_two_digits(text, seconds / SECONDS_PER_HOUR % HOURS_PER_DAY);
    put_two_digits(text + 2, seconds / SECONDS_PER_MINUTE % SECONDS_PER_MINUTE);
    put_two_digits(text + 4, seconds % SECONDS_PER_MINUTE);
    set_string(value, text, TIME_TEXT_LENGTH);
}

static unsigned two_digits_at(const byte *text)
{
    return (text[0] - '0') * 10 + text[1] - '0';
}

static void store_time(const Value *value)
{
    unsigned seconds;
    unsigned ticks;
    unsigned now;
    int index;
    if (value->length != TIME_TEXT_LENGTH)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    for (index = 0; index < TIME_TEXT_LENGTH; index++)
        if (!is_digit(value->text[index]))
            raise_error(ERROR_ILLEGAL_QUANTITY);
    if (two_digits_at(value->text) >= HOURS_PER_DAY || two_digits_at(value->text + 2) >= SECONDS_PER_MINUTE
        || two_digits_at(value->text + 4) >= SECONDS_PER_MINUTE)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    seconds = two_digits_at(value->text) * SECONDS_PER_HOUR + two_digits_at(value->text + 2) * SECONDS_PER_MINUTE
            + two_digits_at(value->text + 4);
    ticks = seconds / SECONDS_PER_HOUR * TICKS_PER_HOUR + seconds % SECONDS_PER_HOUR * TICKS_PER_HOUR / SECONDS_PER_HOUR;
    now = timer_ticks();
    clock_origin_ticks = ticks > now ? now + TICKS_PER_DAY - ticks : now - ticks;
}

static long load_element(const VariableReference *reference)
{
    unsigned address = reference->address;
    if (reference->is_integer)
        return (short)(ram_read(address) | ram_read(address + 1) << 8);
    return (long)((unsigned long)ram_read(address) | (unsigned long)ram_read(address + 1) << 8
                  | (unsigned long)ram_read(address + 2) << 16 | (unsigned long)ram_read(address + 3) << 24);
}

static void store_element(const VariableReference *reference, long number)
{
    unsigned bytes = reference->is_integer ? INTEGER_ELEMENT_BYTES : NUMBER_ELEMENT_BYTES;
    unsigned index;
    for (index = 0; index < bytes; index++)
        ram_write(reference->address + index, (byte)(number >> (8 * index)));
}

static void load_variable(const VariableReference *reference, Value *value)
{
    if (is_time_variable(reference)) {
        load_time(value);
    } else if (is_date_variable(reference)) {
        load_date(value);
    } else if (reference->is_string) {
        StringVariable *variable = &string_variables[reference->index];
        set_string(value, variable->text, variable->length);
    } else if (reference->is_element) {
        set_number(value, load_element(reference));
    } else {
        set_number(value, numeric_variables[reference->index].value);
    }
}

static void store_variable(const VariableReference *reference, const Value *value)
{
    if (reference->is_string != value->is_string)
        raise_error(ERROR_TYPE_MISMATCH);
    if (is_date_variable(reference))
        raise_error(ERROR_SYNTAX);
    if (reference->is_integer && (value->number < SMALLEST_INTEGER || value->number > LARGEST_INTEGER))
        raise_error(ERROR_ILLEGAL_QUANTITY);
    if (is_time_variable(reference)) {
        store_time(value);
    } else if (reference->is_string) {
        StringVariable *variable = &string_variables[reference->index];
        variable->length = value->length;
        memcpy(variable->text, value->text, value->length);
    } else if (reference->is_element) {
        store_element(reference, value->number);
    } else {
        numeric_variables[reference->index].value = value->number;
    }
}

static void require_numbers(const Value *left, const Value *right)
{
    if (left->is_string || right->is_string)
        raise_error(ERROR_TYPE_MISMATCH);
}

static long parse_unsigned_number(void)
{
    long number = 0;
    skip_spaces();
    while (is_digit(*text_position))
        number = number * 10 + (*text_position++ - '0');
    if (*text_position == '.') {
        text_position++;
        while (is_digit(*text_position))
            text_position++;
    }
    return number;
}

static unsigned parse_line_number(void)
{
    long number;
    if (!is_digit(peek_character()))
        raise_error(ERROR_SYNTAX);
    number = parse_unsigned_number();
    if (number > MAX_LINE_NUMBER)
        raise_error(ERROR_SYNTAX);
    return number;
}

static void evaluate_string_literal(Value *result)
{
    const byte *start = ++text_position;
    while (*text_position && *text_position != QUOTE)
        text_position++;
    set_string(result, start, text_position - start);
    if (*text_position == QUOTE)
        text_position++;
}

static long evaluate_number(void)
{
    Value value;
    evaluate(&value);
    if (value.is_string)
        raise_error(ERROR_TYPE_MISMATCH);
    return value.number;
}

static void evaluate_character_function(Value *result)
{
    long code;
    byte character;
    expect('(');
    code = evaluate_number();
    expect(')');
    if (code < 0 || code > MAX_BYTE)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    character = (byte)code;
    set_string(result, &character, 1);
}

static void evaluate_string_argument(Value *result)
{
    evaluate(result);
    if (!result->is_string)
        raise_error(ERROR_TYPE_MISMATCH);
}

static long evaluate_count_argument(void)
{
    long count = evaluate_number();
    if (count < 0 || count > MAX_BYTE)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    return count;
}

static void keep_substring(Value *text, long start, long length)
{
    if (start > text->length)
        start = text->length;
    if (length > text->length - start)
        length = text->length - start;
    memmove(text->text, text->text + start, length);
    text->length = length;
}

static void evaluate_substring_function(Value *result, byte token)
{
    long start = 0;
    long length;
    expect('(');
    evaluate_string_argument(result);
    expect(',');
    if (token == TOKEN_MID) {
        start = evaluate_count_argument() - 1;
        if (start < 0)
            raise_error(ERROR_ILLEGAL_QUANTITY);
        length = accept(',') ? evaluate_count_argument() : MAX_BYTE;
    } else {
        length = evaluate_count_argument();
        if (token == TOKEN_RIGHT && length < result->length)
            start = result->length - length;
    }
    expect(')');
    keep_substring(result, start, length);
}

static void evaluate_value_function(Value *result)
{
    Value text;
    long number = 0;
    int negative = 0;
    int index = 0;
    expect('(');
    evaluate_string_argument(&text);
    expect(')');
    while (index < text.length && text.text[index] == SPACE)
        index++;
    if (index < text.length && (text.text[index] == '-' || text.text[index] == '+'))
        negative = text.text[index++] == '-';
    while (index < text.length && is_digit(text.text[index]))
        number = number * 10 + text.text[index++] - '0';
    set_number(result, negative ? -number : number);
}

static unsigned long next_random(void)
{
    random_state = random_state * RANDOM_MULTIPLIER + RANDOM_INCREMENT;
    return random_state >> RANDOM_OUTPUT_SHIFT;
}

static void evaluate_random_function(Value *result)
{
    long limit;
    expect('(');
    limit = evaluate_number();
    expect(')');
    if (limit < 0) {
        random_state = (unsigned long)-limit;
        set_number(result, 0);
        return;
    }
    if (limit == 0)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    set_number(result, (long)(next_random() % (unsigned long)limit));
}

static void evaluate_factor(Value *result)
{
    VariableReference reference;
    byte character = peek_character();
    if (is_digit(character) || character == '.') {
        set_number(result, parse_unsigned_number());
        return;
    }
    if (character == QUOTE) {
        evaluate_string_literal(result);
        return;
    }
    if (character == '(') {
        text_position++;
        evaluate(result);
        expect(')');
        return;
    }
    if (character == TOKEN_CHR) {
        text_position++;
        evaluate_character_function(result);
        return;
    }
    if (character == TOKEN_LEFT || character == TOKEN_RIGHT || character == TOKEN_MID) {
        text_position++;
        evaluate_substring_function(result, character);
        return;
    }
    if (character == TOKEN_RND) {
        text_position++;
        evaluate_random_function(result);
        return;
    }
    if (character == TOKEN_VAL) {
        text_position++;
        evaluate_value_function(result);
        return;
    }
    if (character == TOKEN_PEEK) {
        long address;
        text_position++;
        expect('(');
        address = evaluate_number();
        expect(')');
        if (address < 0 || address > MAX_POKE_ADDRESS)
            raise_error(ERROR_ILLEGAL_QUANTITY);
        set_number(result, machine_peek((unsigned)address));
        return;
    }
    if (parse_variable(&reference)) {
        load_variable(&reference, result);
        return;
    }
    raise_error(ERROR_SYNTAX);
}

static long integer_power(long base, long exponent)
{
    long result = 1;
    if (exponent < 0)
        return base == 1 ? 1 : 0;
    while (exponent--)
        result *= base;
    return result;
}

static void evaluate_power(Value *result)
{
    Value exponent;
    evaluate_factor(result);
    while (accept('^')) {
        evaluate_factor(&exponent);
        require_numbers(result, &exponent);
        result->number = integer_power(result->number, exponent.number);
    }
}

static void evaluate_unary(Value *result)
{
    if (accept('-')) {
        evaluate_unary(result);
        if (result->is_string)
            raise_error(ERROR_TYPE_MISMATCH);
        result->number = -result->number;
        return;
    }
    if (accept('+')) {
        evaluate_unary(result);
        return;
    }
    evaluate_power(result);
}

static void evaluate_product(Value *result)
{
    Value right;
    evaluate_unary(result);
    for (;;) {
        byte operation = peek_character();
        if (operation != '*' && operation != '/')
            return;
        text_position++;
        evaluate_unary(&right);
        require_numbers(result, &right);
        if (operation == '*') {
            result->number *= right.number;
        } else {
            if (right.number == 0)
                raise_error(ERROR_DIVISION_BY_ZERO);
            result->number /= right.number;
        }
    }
}

static void concatenate(Value *result, const Value *right)
{
    if (result->length + right->length > STRING_CAPACITY)
        raise_error(ERROR_STRING_TOO_LONG);
    memcpy(result->text + result->length, right->text, right->length);
    result->length += right->length;
}

static void evaluate_sum(Value *result)
{
    Value right;
    evaluate_product(result);
    for (;;) {
        byte operation = peek_character();
        if (operation != '+' && operation != '-')
            return;
        text_position++;
        evaluate_product(&right);
        if (operation == '+' && result->is_string && right.is_string) {
            concatenate(result, &right);
            continue;
        }
        require_numbers(result, &right);
        result->number = operation == '+' ? result->number + right.number : result->number - right.number;
    }
}

static int parse_relation(void)
{
    int relation = 0;
    for (;;) {
        byte character = peek_character();
        if (character == '<')
            relation |= RELATION_LESS;
        else if (character == '=')
            relation |= RELATION_EQUAL;
        else if (character == '>')
            relation |= RELATION_GREATER;
        else
            return relation;
        text_position++;
    }
}

static int compare_values(const Value *left, const Value *right)
{
    int index;
    if (left->is_string != right->is_string)
        raise_error(ERROR_TYPE_MISMATCH);
    if (!left->is_string)
        return left->number < right->number ? -1 : left->number > right->number;
    for (index = 0; index < left->length && index < right->length; index++)
        if (left->text[index] != right->text[index])
            return left->text[index] < right->text[index] ? -1 : 1;
    return left->length < right->length ? -1 : left->length > right->length;
}

static void evaluate(Value *result)
{
    Value right;
    int relation;
    int order;
    int holds;
    evaluate_sum(result);
    relation = parse_relation();
    if (!relation)
        return;
    evaluate_sum(&right);
    order = compare_values(result, &right);
    holds = (order < 0 && relation & RELATION_LESS)
         || (order == 0 && relation & RELATION_EQUAL)
         || (order > 0 && relation & RELATION_GREATER);
    set_number(result, holds ? -1 : 0);
}

static void print_value(const Value *value)
{
    int index;
    if (!value->is_string) {
        print_number(value->number);
        return;
    }
    for (index = 0; index < value->length; index++)
        screen_put(value->text[index]);
}

static void tab_to_next_zone(void)
{
    int column = screen_column();
    int target = (column / PRINT_ZONE_WIDTH + 1) * PRINT_ZONE_WIDTH;
    while (column++ < target)
        screen_put(PETSCII_RIGHT);
}

static void statement_print(void)
{
    int ends_line = 1;
    Value value;
    while (!at_statement_end()) {
        if (accept(';')) {
            ends_line = 0;
            continue;
        }
        if (accept(',')) {
            ends_line = 0;
            tab_to_next_zone();
            continue;
        }
        evaluate(&value);
        print_value(&value);
        ends_line = 1;
    }
    if (ends_line)
        screen_put(PETSCII_RETURN);
}

static const byte *skip_input_spaces(const byte *field)
{
    while (*field == SPACE)
        field++;
    return field;
}

static int read_numeric_field(const byte **field, VariableReference *target)
{
    const byte *cursor = skip_input_spaces(*field);
    int negative = 0;
    long number = 0;
    Value value;
    if (*cursor == ',' || *cursor == 0) {
        *field = cursor;
        return 1;
    }
    if (*cursor == '-' || *cursor == '+')
        negative = *cursor++ == '-';
    if (!is_digit(*cursor) && *cursor != '.')
        return 0;
    while (is_digit(*cursor))
        number = number * 10 + (*cursor++ - '0');
    if (*cursor == '.') {
        cursor++;
        while (is_digit(*cursor))
            cursor++;
    }
    cursor = skip_input_spaces(cursor);
    if (*cursor != ',' && *cursor != 0)
        return 0;
    set_number(&value, negative ? -number : number);
    store_variable(target, &value);
    *field = cursor;
    return 1;
}

static int read_string_field(const byte **field, VariableReference *target)
{
    const byte *cursor = skip_input_spaces(*field);
    const byte *start;
    int length;
    Value value;
    if (*cursor == QUOTE) {
        start = ++cursor;
        while (*cursor && *cursor != QUOTE)
            cursor++;
        length = cursor - start;
        if (*cursor == QUOTE)
            cursor++;
        cursor = skip_input_spaces(cursor);
    } else {
        start = cursor;
        while (*cursor && *cursor != ',')
            cursor++;
        length = cursor - start;
    }
    if (length > STRING_CAPACITY)
        length = STRING_CAPACITY;
    set_string(&value, start, length);
    store_variable(target, &value);
    *field = cursor;
    return 1;
}

static int read_input_values(VariableReference *targets, int count)
{
    int filled = 0;
    while (filled < count) {
        const byte *field;
        screen_print(filled == 0 ? "? " : "?? ");
        editor_read_line(input_line, 1);
        field = input_line;
        for (;;) {
            VariableReference *target = &targets[filled];
            int accepted = target->is_string ? read_string_field(&field, target) : read_numeric_field(&field, target);
            if (!accepted)
                return 0;
            filled++;
            if (*field == 0)
                break;
            field++;
            if (filled == count) {
                screen_print("?EXTRA IGNORED");
                screen_put(PETSCII_RETURN);
                return 1;
            }
        }
    }
    return 1;
}

static void skip_data_statement(void)
{
    int in_quotes = 0;
    while (*text_position && (in_quotes || *text_position != ':')) {
        if (*text_position == QUOTE)
            in_quotes = !in_quotes;
        text_position++;
    }
}

static void locate_data_item(void)
{
    const byte *cursor;
    int in_quotes = 0;
    if (data_item)
        return;
    if (data_line >= program_size)
        raise_error(ERROR_OUT_OF_DATA);
    cursor = data_search ? data_search : line_text(data_line);
    for (;;) {
        if (*cursor == 0) {
            data_line = next_line(data_line);
            if (data_line >= program_size)
                raise_error(ERROR_OUT_OF_DATA);
            cursor = line_text(data_line);
            in_quotes = 0;
            continue;
        }
        if (*cursor == QUOTE)
            in_quotes = !in_quotes;
        else if (*cursor == TOKEN_DATA && !in_quotes) {
            data_item = cursor + 1;
            return;
        }
        cursor++;
    }
}

static void read_data_value(VariableReference *target)
{
    byte item[LINE_CAPACITY];
    const byte *cursor;
    const byte *field = item;
    int length = 0;
    int in_quotes = 0;
    Value zero;
    locate_data_item();
    cursor = data_item;
    while (*cursor && (in_quotes || (*cursor != ',' && *cursor != ':'))) {
        if (*cursor == QUOTE)
            in_quotes = !in_quotes;
        if (length < LINE_CAPACITY - 1)
            item[length++] = *cursor;
        cursor++;
    }
    item[length] = 0;
    if (*cursor == ',') {
        data_item = cursor + 1;
    } else {
        data_item = 0;
        data_search = cursor;
    }
    if (target->is_string) {
        read_string_field(&field, target);
        return;
    }
    set_number(&zero, 0);
    store_variable(target, &zero);
    if (!read_numeric_field(&field, target))
        raise_error(ERROR_SYNTAX);
}

static void statement_read(void)
{
    do {
        VariableReference target;
        if (!parse_variable(&target))
            raise_error(ERROR_SYNTAX);
        read_data_value(&target);
    } while (accept(','));
}

static void statement_get(void)
{
    VariableReference target;
    Value value;
    byte key;
    if (!parse_variable(&target))
        raise_error(ERROR_SYNTAX);
    key = editor_take_key();
    if (key == PETSCII_STOP) {
        stop_key_taken = 1;
        key = 0;
    }
    if (target.is_string)
        set_string(&value, &key, key ? 1 : 0);
    else
        set_number(&value, is_digit(key) ? key - '0' : 0);
    store_variable(&target, &value);
}

static void statement_input(void)
{
    VariableReference targets[INPUT_VARIABLE_CAPACITY];
    const byte *prompt = 0;
    int prompt_length = 0;
    int count = 0;
    int index;
    if (peek_character() == QUOTE) {
        prompt = ++text_position;
        while (*text_position && *text_position != QUOTE)
            text_position++;
        prompt_length = text_position - prompt;
        if (*text_position == QUOTE)
            text_position++;
        expect(';');
    }
    do {
        if (count == INPUT_VARIABLE_CAPACITY || !parse_variable(&targets[count]))
            raise_error(ERROR_SYNTAX);
        count++;
    } while (accept(','));
    for (;;) {
        for (index = 0; index < prompt_length; index++)
            screen_put(prompt[index]);
        if (read_input_values(targets, count))
            return;
        screen_print("?REDO FROM START");
        screen_put(PETSCII_RETURN);
    }
}

static void jump_to_line(unsigned number)
{
    unsigned offset = find_line(number);
    if (offset == NO_LINE)
        raise_error(ERROR_UNDEFINED_STATEMENT);
    current_line = offset;
    text_position = line_text(offset);
    program_running = 1;
    jump_pending = 1;
}

static void statement_goto(void)
{
    jump_to_line(parse_line_number());
}

static void statement_run(void)
{
    if (!at_statement_end()) {
        unsigned number = parse_line_number();
        clear_variables();
        jump_to_line(number);
        return;
    }
    clear_variables();
    if (program_size == 0) {
        end_requested = 1;
        return;
    }
    current_line = 0;
    text_position = line_text(0);
    program_running = 1;
    jump_pending = 1;
}

static void statement_poke(void)
{
    long address = evaluate_number();
    long value;
    expect(',');
    value = evaluate_number();
    if (address < 0 || address > MAX_POKE_ADDRESS || value < 0 || value > MAX_BYTE)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    machine_poke((unsigned)address, (byte)value);
}

static void list_line(unsigned offset)
{
    const byte *text = line_text(offset);
    int in_quotes = 0;
    print_decimal(line_number_at(offset));
    screen_put(SPACE);
    for (; *text; text++) {
        const char *keyword = in_quotes ? 0 : keyword_text(*text);
        if (*text == QUOTE)
            in_quotes = !in_quotes;
        if (keyword)
            screen_print(keyword);
        else
            screen_put(*text);
    }
    screen_put(PETSCII_RETURN);
}

static void statement_list(void)
{
    unsigned first = 0;
    unsigned last = MAX_LINE_NUMBER;
    unsigned offset;
    if (is_digit(peek_character())) {
        first = parse_line_number();
        last = first;
    }
    if (accept('-'))
        last = is_digit(peek_character()) ? parse_line_number() : MAX_LINE_NUMBER;
    if (!at_statement_end())
        raise_error(ERROR_SYNTAX);
    for (offset = 0; offset < program_size; offset = next_line(offset)) {
        word number = line_number_at(offset);
        if (number < first)
            continue;
        if (number > last)
            break;
        list_line(offset);
        screen_refresh();
        if (editor_stop_pressed())
            break;
    }
}

static void statement_for(void)
{
    VariableReference reference;
    ForFrame *frame;
    long start;
    long limit;
    long step = 1;
    int index;
    if (!parse_variable(&reference) || reference.is_string || reference.is_element)
        raise_error(ERROR_SYNTAX);
    expect('=');
    start = evaluate_number();
    expect(TOKEN_TO);
    limit = evaluate_number();
    if (accept(TOKEN_STEP))
        step = evaluate_number();
    numeric_variables[reference.index].value = start;
    for (index = 0; index < for_depth; index++) {
        if (for_stack[index].variable == reference.index) {
            for_depth = index;
            break;
        }
    }
    if (for_depth == FOR_STACK_CAPACITY)
        raise_error(ERROR_OUT_OF_MEMORY);
    frame = &for_stack[for_depth++];
    frame->variable = reference.index;
    frame->limit = limit;
    frame->step = step;
    frame->line = current_line;
    frame->position = text_position;
    iteration_started = timer_clock();
}

static void pace_loop_iteration(void)
{
    unsigned target = iteration_started + FOR_ITERATION_CLOCKS;
    unsigned now = timer_clock();
    while ((int)(now - target) < 0 && target - now <= FOR_ITERATION_CLOCKS) {
        sid_update(now);
        now = timer_clock();
    }
    iteration_started = now - target < FOR_ITERATION_CLOCKS ? target : now;
}

static int loop_continues(const ForFrame *frame, long counter)
{
    return frame->step >= 0 ? counter <= frame->limit : counter >= frame->limit;
}

static void statement_next(void)
{
    do {
        VariableReference reference;
        ForFrame *frame;
        long *counter;
        pace_loop_iteration();
        if (parse_variable(&reference)) {
            int index = for_depth - 1;
            if (reference.is_string || reference.is_element)
                raise_error(ERROR_SYNTAX);
            while (index >= 0 && for_stack[index].variable != reference.index)
                index--;
            if (index < 0)
                raise_error(ERROR_NEXT_WITHOUT_FOR);
            for_depth = index + 1;
        } else if (for_depth == 0) {
            raise_error(ERROR_NEXT_WITHOUT_FOR);
        }
        frame = &for_stack[for_depth - 1];
        counter = &numeric_variables[frame->variable].value;
        *counter += frame->step;
        if (loop_continues(frame, *counter)) {
            current_line = frame->line;
            text_position = frame->position;
            return;
        }
        for_depth--;
    } while (accept(','));
}

static void statement_if(void)
{
    Value condition;
    int holds;
    evaluate(&condition);
    holds = condition.is_string ? condition.length != 0 : condition.number != 0;
    if (accept(TOKEN_GOTO)) {
        if (holds)
            statement_goto();
        else
            skip_rest_of_line();
        return;
    }
    expect(TOKEN_THEN);
    if (!holds) {
        skip_rest_of_line();
        return;
    }
    if (is_digit(peek_character()))
        statement_goto();
    else
        execute_statement();
}

static void statement_assignment(void)
{
    VariableReference reference;
    Value value;
    if (!parse_variable(&reference))
        raise_error(ERROR_SYNTAX);
    expect('=');
    evaluate(&value);
    store_variable(&reference, &value);
}

static void store_numbered_line(const byte *source)
{
    unsigned number;
    text_position = source;
    number = parse_line_number();
    skip_spaces();
    tokenize(text_position, stored_text);
    store_line(number, stored_text);
}

static void clear_program(void)
{
    program_size = 0;
    loaded_program_end = 0;
    clear_variables();
}

static unsigned disk_word(unsigned offset)
{
    return disk_read_byte(offset) | disk_read_byte(offset + 1) << 8;
}

static unsigned scan_disk_file(unsigned file, byte *name, unsigned *blocks)
{
    byte line[LINE_CAPACITY];
    unsigned bytes = PROGRAM_LINK_BYTES;
    unsigned offset = disk_read_text(file, name);
    if (disk_read_byte(offset) == DISK_BINARY_MARKER) {
        bytes = disk_word(offset + 1);
        *blocks = (bytes + BLOCK_DATA_BYTES - 1) / BLOCK_DATA_BYTES;
        return offset + BINARY_HEADER_BYTES + bytes;
    }
    for (;;) {
        offset = disk_read_text(offset, line);
        if (!line[0])
            break;
        bytes += string_length((const char *)line) + LINE_OVERHEAD_BYTES;
    }
    *blocks = (bytes + BLOCK_DATA_BYTES - 1) / BLOCK_DATA_BYTES;
    return offset;
}

static int decimal_digits(unsigned number)
{
    int digits = 1;
    while (number >= 10) {
        number /= 10;
        digits++;
    }
    return digits;
}

static void append_directory_entry(unsigned blocks, const char *name)
{
    byte text[LINE_CAPACITY];
    int length = 0;
    int padding = DIRECTORY_BLOCK_WIDTH - decimal_digits(blocks);
    int name_length = string_length(name);
    while (padding-- > 0)
        text[length++] = SPACE;
    text[length++] = QUOTE;
    memcpy(text + length, name, name_length);
    length += name_length;
    text[length++] = QUOTE;
    padding = DIRECTORY_NAME_WIDTH - name_length + 1;
    while (padding-- > 0)
        text[length++] = SPACE;
    memcpy(text + length, "PRG", 3);
    length += 3;
    text[length] = 0;
    append_line(blocks, text);
}

static void load_directory(void)
{
    unsigned used_blocks = 0;
    unsigned file = 0;
    clear_program();
    append_line(0, (const byte *)disk_header);
    while (disk_has_file(file)) {
        byte name[LINE_CAPACITY];
        unsigned blocks;
        file = scan_disk_file(file, name, &blocks);
        used_blocks += blocks;
        append_directory_entry(blocks, (const char *)name);
    }
    append_line(DISK_BLOCKS - used_blocks, (const byte *)"BLOCKS FREE.");
}

static void import_basic_from_memory(void)
{
    byte text[LINE_CAPACITY];
    unsigned address = BASIC_START;
    clear_program();
    for (;;) {
        unsigned link = ram_read(address) | ram_read(address + 1) << 8;
        unsigned number = ram_read(address + 2) | ram_read(address + 3) << 8;
        unsigned source = address + 4;
        int length = 0;
        byte character;
        if (link <= address)
            return;
        while ((character = ram_read(source++)) != 0)
            if (length < LINE_CAPACITY - 1)
                text[length++] = character;
        text[length] = 0;
        store_line(number, text);
        address = link;
    }
}

static unsigned binary_file_address(unsigned content)
{
    return disk_word(content + BINARY_HEADER_BYTES);
}

static int is_loadable_binary(unsigned content)
{
    return disk_read_byte(content) == DISK_BINARY_MARKER && disk_word(content + 1) >= LOAD_ADDRESS_BYTES;
}

static unsigned copy_binary_file(unsigned content, unsigned start_address)
{
    unsigned size = disk_word(content + 1);
    unsigned data = content + BINARY_HEADER_BYTES;
    unsigned address = start_address;
    unsigned index;
    for (index = LOAD_ADDRESS_BYTES; index < size && address <= MAX_ADDRESS; index++)
        machine_poke(address++, disk_read_byte(data + index));
    if (start_address == BASIC_START) {
        import_basic_from_memory();
        loaded_program_end = address;
    }
    return address;
}

static void load_binary_file(unsigned content, int to_file_address)
{
    if (!is_loadable_binary(content))
        return;
    copy_binary_file(content, to_file_address ? binary_file_address(content) : BASIC_START);
}

static void load_program_file(unsigned file, int to_file_address)
{
    byte line[LINE_CAPACITY];
    unsigned offset = disk_read_text(file, line);
    if (disk_read_byte(offset) == DISK_BINARY_MARKER) {
        load_binary_file(offset, to_file_address);
        return;
    }
    clear_program();
    for (;;) {
        offset = disk_read_text(offset, line);
        if (!line[0])
            break;
        store_numbered_line(line);
    }
}

static int file_name_matches(const Value *pattern, const char *name)
{
    int index;
    for (index = 0; index < pattern->length; index++) {
        if (pattern->text[index] == '*')
            return 1;
        if (!name[index] || (byte)name[index] != pattern->text[index])
            return 0;
    }
    return !name[index];
}

static unsigned find_disk_file(const Value *pattern)
{
    unsigned file = 0;
    while (disk_has_file(file)) {
        byte name[LINE_CAPACITY];
        unsigned blocks;
        unsigned next_file = scan_disk_file(file, name, &blocks);
        if (file_name_matches(pattern, (const char *)name))
            return file;
        file = next_file;
    }
    return NO_DISK_FILE;
}

int basic_load_file(const byte *name, int name_length, int to_file_address, unsigned load_address, unsigned *end_address)
{
    byte file_name[LINE_CAPACITY];
    Value pattern;
    unsigned file;
    unsigned content;
    if (name_length <= 0 || name_length > STRING_CAPACITY)
        return 0;
    pattern.is_string = 1;
    pattern.number = 0;
    pattern.length = name_length;
    memcpy(pattern.text, name, name_length);
    file = find_disk_file(&pattern);
    if (file == NO_DISK_FILE)
        return 0;
    content = disk_read_text(file, file_name);
    if (!is_loadable_binary(content))
        return 0;
    *end_address = copy_binary_file(content, to_file_address ? binary_file_address(content) : load_address);
    return 1;
}

static int is_directory_name(const Value *name)
{
    return name->length == 1 && name->text[0] == '$';
}

static void statement_load(void)
{
    Value name;
    long device = TAPE_DEVICE;
    long secondary_address = 0;
    unsigned file = NO_DISK_FILE;
    if (at_statement_end())
        raise_error(ERROR_NOT_IMPLEMENTED);
    evaluate(&name);
    if (!name.is_string)
        raise_error(ERROR_TYPE_MISMATCH);
    if (accept(',')) {
        device = evaluate_number();
        if (accept(','))
            secondary_address = evaluate_number();
    }
    if (device == TAPE_DEVICE)
        raise_error(ERROR_NOT_IMPLEMENTED);
    if (device != DISK_DEVICE)
        raise_error(ERROR_DEVICE_NOT_PRESENT);
    if (name.length == 0)
        raise_error(ERROR_MISSING_FILE_NAME);
    screen_put(PETSCII_RETURN);
    screen_print("SEARCHING FOR ");
    print_value(&name);
    screen_put(PETSCII_RETURN);
    if (!is_directory_name(&name)) {
        file = find_disk_file(&name);
        if (file == NO_DISK_FILE)
            raise_error(ERROR_FILE_NOT_FOUND);
    }
    screen_print("LOADING");
    screen_put(PETSCII_RETURN);
    if (file != NO_DISK_FILE)
        load_program_file(file, secondary_address != 0);
    else
        load_directory();
    end_requested = 1;
}

static void statement_new(void)
{
    sid_silence();
    clear_program();
    end_requested = 1;
}

static void execute_statement(void)
{
    byte token = peek_character();
    if (token == 0 || token == ':')
        return;
    if (token < 0x80) {
        statement_assignment();
        return;
    }
    text_position++;
    switch (token) {
    case TOKEN_PRINT:
        statement_print();
        return;
    case TOKEN_INPUT:
        statement_input();
        return;
    case TOKEN_GOTO:
        statement_goto();
        return;
    case TOKEN_END:
        end_requested = 1;
        return;
    case TOKEN_POKE:
        statement_poke();
        return;
    case TOKEN_LIST:
        statement_list();
        return;
    case TOKEN_RUN:
        statement_run();
        return;
    case TOKEN_FOR:
        statement_for();
        return;
    case TOKEN_NEXT:
        statement_next();
        return;
    case TOKEN_IF:
        statement_if();
        return;
    case TOKEN_LET:
        statement_assignment();
        return;
    case TOKEN_REM:
        skip_rest_of_line();
        return;
    case TOKEN_CLR:
        clear_variables();
        return;
    case TOKEN_DATA:
        skip_data_statement();
        return;
    case TOKEN_DIM:
        statement_dim();
        return;
    case TOKEN_GET:
        statement_get();
        return;
    case TOKEN_READ:
        statement_read();
        return;
    case TOKEN_RESTORE:
        restore_data();
        return;
    case TOKEN_NEW:
        statement_new();
        return;
    case TOKEN_LOAD:
        statement_load();
        return;
    case TOKEN_SYS:
        statement_sys();
        return;
    case TOKEN_SAVE:
    case TOKEN_GOSUB:
    case TOKEN_RETURN:
    case TOKEN_PEEK:
        raise_error(ERROR_NOT_IMPLEMENTED);
    }
    raise_error(ERROR_SYNTAX);
}

static void report_break(void)
{
    if (screen_column() != 0)
        screen_put(PETSCII_RETURN);
    screen_print("BREAK IN ");
    print_decimal(line_number_at(current_line));
    screen_put(PETSCII_RETURN);
}

static int stop_requested(void)
{
    if (stop_key_taken) {
        stop_key_taken = 0;
        return 1;
    }
    if (++statements_since_stop_check < STOP_CHECK_INTERVAL)
        return 0;
    statements_since_stop_check = 0;
    return editor_stop_pressed();
}

static int advance_to_next_statement(void)
{
    skip_spaces();
    if (*text_position == ':') {
        text_position++;
        return 1;
    }
    if (*text_position != 0)
        raise_error(ERROR_SYNTAX);
    if (!program_running)
        return 0;
    current_line = next_line(current_line);
    if (current_line >= program_size)
        return 0;
    text_position = line_text(current_line);
    return 1;
}

static void refresh_when_frame_due(void)
{
    unsigned now = timer_clock();
    sid_update(now);
    if (now - frame_started < FRAME_CLOCKS)
        return;
    frame_started = now;
    screen_refresh();
}

static void report_machine_code_break(void)
{
    sid_silence();
    screen_restore_text_mode();
    if (program_running) {
        report_break();
    } else {
        if (screen_column() != 0)
            screen_put(PETSCII_RETURN);
        screen_print("BREAK");
        screen_put(PETSCII_RETURN);
    }
    program_running = 0;
    end_requested = 1;
}

static void statement_sys(void)
{
    long address = evaluate_number();
    if (address < 0 || address > MAX_ADDRESS)
        raise_error(ERROR_ILLEGAL_QUANTITY);
    cpu_call((unsigned)address);
    while (!cpu_run(CPU_INSTRUCTIONS_PER_CHECK)) {
        refresh_when_frame_due();
        if (editor_stop_pressed()) {
            report_machine_code_break();
            return;
        }
    }
}

static void execute(void)
{
    end_requested = 0;
    jump_pending = 0;
    for (;;) {
        execute_statement();
        if (end_requested)
            break;
        if (jump_pending)
            jump_pending = 0;
        else if (!advance_to_next_statement())
            break;
        if (program_running) {
            refresh_when_frame_due();
            if (stop_requested()) {
                report_break();
                break;
            }
        }
    }
    if (program_running)
        sid_silence();
    program_running = 0;
}

static void execute_direct_line(void)
{
    program_running = 0;
    current_line = NO_LINE;
    text_position = direct_line;
    for_depth = 0;
    execute();
    print_ready();
}

static int text_differs(const byte *text, const char *expected, unsigned length)
{
    unsigned index;
    for (index = 0; index < length; index++)
        if (text[index] != (byte)expected[index])
            return 1;
    return 0;
}

static int is_reboot_command(const byte *cursor)
{
    static const char *const commands[] = {"EXIT", "RESET"};
    unsigned index;
    for (index = 0; index < sizeof commands / sizeof commands[0]; index++) {
        unsigned length = string_length(commands[index]);
        const byte *rest = cursor + length;
        if (text_differs(cursor, commands[index], length))
            continue;
        while (*rest == SPACE)
            rest++;
        if (*rest == 0)
            return 1;
    }
    return 0;
}

static void process_entered_line(void)
{
    const byte *cursor = entered_line;
    while (*cursor == SPACE)
        cursor++;
    if (*cursor == 0)
        return;
    if (is_reboot_command(cursor)) {
        sid_silence();
        machine_reboot();
    }
    if (is_digit(*cursor)) {
        store_numbered_line(cursor);
        return;
    }
    tokenize(cursor, direct_line);
    execute_direct_line();
}

static void report_error(void)
{
    sid_silence();
    if (screen_column() != 0)
        screen_put(PETSCII_RETURN);
    screen_put('?');
    screen_print(pending_error);
    if (program_running && current_line != NO_LINE) {
        screen_print(" IN ");
        print_decimal(line_number_at(current_line));
    }
    screen_put(PETSCII_RETURN);
    program_running = 0;
    print_ready();
}

static void print_banner(void)
{
    screen_put(PETSCII_RETURN);
    screen_print("    **** COMMODORE 64 BASIC V2 ****");
    screen_put(PETSCII_RETURN);
    screen_put(PETSCII_RETURN);
    screen_print(" 64K RAM SYSTEM  38911 BASIC BYTES FREE");
    screen_put(PETSCII_RETURN);
    screen_put(PETSCII_RETURN);
    print_ready();
}

void basic_run(void)
{
    clock_origin_ticks = timer_ticks();
    random_state = timer_clock();
    print_banner();
    if (setjmp(error_trap))
        report_error();
    for (;;) {
        editor_read_line(entered_line, 0);
        process_entered_line();
    }
}
