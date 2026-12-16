.encoding "screencode_upper"
#import "generated/constants.asm"

.const CHARSET = $4000
.const SCREEN = $4800
.const SPRITE_DATA = $4c00
.const SPRITE_POINTERS = SCREEN + $3f8
.const BITMAP = $6000
.const COLOR_RAM = $d800
.const VIC_BANK_BITS = %10
.const D018_TEXT = ((SCREEN & $3fff) / $400) << 4 | ((CHARSET & $3fff) / $800) << 1
.const D018_BITMAP = ((SCREEN & $3fff) / $400) << 4 | %1000
.const D011_TEXT = %00011011
.const D011_BITMAP = %00111011
.const D016_MULTICOLOR = %00011000
.const FIRST_SPRITE_POINTER = (SPRITE_DATA & $3fff) / 64

.const BLACK = 0
.const WHITE = 1
.const RED = 2
.const CYAN = 3
.const PURPLE = 4
.const GREEN = 5
.const BLUE = 6
.const YELLOW = 7
.const ORANGE = 8
.const BROWN = 9
.const LIGHT_RED = 10
.const DARK_GREY = 11
.const GREY = 12
.const LIGHT_GREEN = 13
.const LIGHT_BLUE = 14
.const LIGHT_GREY = 15

.const NONE = $ff
.const HUNTER_COUNT = 3
.const VAN_HELSING = 0
.const ZDENEK = 1
.const HOLMWOOD = 2
.const VAMPIRE = 3
.const ALL_HUNTERS = %00000111

.const SIDE_HUNTERS = 0
.const SIDE_VAMPIRE = 1
.const RULES_CLASSIC = 0
.const RULES_NEW = 1

.const PHASE_LAIR = 0
.const PHASE_VAMPIRE = 1
.const PHASE_MOVING = 2
.const PHASE_FIGHTING = 3
.const PHASE_FLEEING = 4
.const PHASE_RETREATING = 5
.const PHASE_OVER = 6

.const RESULT_VAMPIRE_KILLED = 1
.const RESULT_CITIES_TURNED = 2
.const RESULT_HUNTERS_DEAD = 3
.const RESULT_TIME_UP = 4

.const PLOT_NONE = 0
.const PLOT_TRAIL = 1
.const PLOT_MAYOR = 2
.const PLOT_THIEF = 3

.const ENCOUNTER_VAMPIRE = 0
.const ENCOUNTER_GUARD = 1

.const TURNS_PER_DAY = 6
.const DAY_TURNS = 3
.const LAST_TURN = 60
.const CITIES_TO_TURN = 6
.const TRAIL_MEMORY = 6
.const ZOMBIE_INTERVAL = 5
.const MAX_ZOMBIES = 3
.const HEALING_EVERY_DAYS = 3
.const HEALING_AFTER_FIGHT = 3
.const ARREST_TURNS = 4
.const TURNS_BETWEEN_PLOTS = 12
.const GUARD_MAX_HP = 2
.const MAX_WOUNDS = 8
.const SCARE_FIGHTS = 3
.const FIRST_THIEF_TURN = 30
.const SECOND_THIEF_TURN = 55

.const CHIP_CRUCIFIX = 0
.const CHIP_PEG = 1
.const CHIP_SILVER = 2
.const CHIP_HOLY_WATER = 3
.const CHIP_HUNTER_DODGE = 4
.const CHIP_HUNTER_ESCAPE = 5
.const CHIP_KNIFE = 6
.const CHIP_SWORD = 7
.const CHIP_PIKE = 8
.const CHIP_AXE = 9
.const HUNTER_CHIP_KINDS = 10
.const VALUABLE_CHIP_KINDS = 4

.const CHIP_STRENGTH = 0
.const CHIP_CLAW = 1
.const CHIP_TEETH = 2
.const CHIP_WOLVES = 3
.const CHIP_RATS = 4
.const CHIP_BATS = 5
.const CHIP_FOG = 6
.const CHIP_SCARE = 7
.const CHIP_VAMPIRE_DODGE = 8
.const CHIP_VAMPIRE_ESCAPE = 9
.const VAMPIRE_CHIP_KINDS = 10
.const CHIP_ZOMBIE_ATTACK = 10

.const ICON_HUNTER_BACK = 20
.const ICON_VAMPIRE_BACK = 21
.const ICON_ZOMBIE = 22
.const ICON_EMPTY = 23

.const ACTIONS_PER_CLASH = 3
.const MAX_CLASHES = 2
.const ZOMBIE_MAX_HP = 2
.const TEETH_HEALING = 2
.const STAKE_CHANCE = 5

.const OUTCOME_NONE = 0
.const OUTCOME_VAMPIRE_KILLED = 1
.const OUTCOME_VAMPIRE_ESCAPED = 2
.const OUTCOME_HUNTERS_GONE = 3
.const OUTCOME_TIME_UP = 4
.const OUTCOME_GUARD_DESTROYED = 5
.const OUTCOME_GUARD_STANDS = 6

.const NEWS_PLAIN = WHITE
.const NEWS_CLUE = YELLOW
.const NEWS_DANGER = RED

.const INPUT_UP = %00000001
.const INPUT_DOWN = %00000010
.const INPUT_LEFT = %00000100
.const INPUT_RIGHT = %00001000
.const INPUT_FIRE = %00010000
.const INPUT_DIRECTIONS = %00001111

.const KEY_SPACE = 0
.const KEY_RETURN = 1
.const KEY_1 = 2
.const KEY_2 = 3
.const KEY_3 = 4
.const KEY_F = 5
.const KEY_G = 6
.const KEY_P = 7
.const KEY_J = 8
.const KEY_DEL = 9
.const KEY_COUNT = 10
.const DIRECTION_KEYS = 4

.const zpPointer = $02
.const zpPointer2 = $04
.const zpPointer3 = $06
.const zpScreen = $08
.const zpColor = $0a
.const zpInline = $0c
.const zpRandom = $0e
.const zpTemp = $10
.const zpMultiplier = $20
.const zpMultiplicand = $22
.const zpProduct = $24
.const zpDividend = $28
.const zpDivisor = $2c
.const zpRemainder = $2e
.const zpCopySource = $30
.const zpCopyTarget = $32
.const zpAi = $40
.const zpMatrixVampireLoss = $50
.const zpMatrixHunterLoss = $52
.const zpMatrixBlocked = $54
.const zpPayLo = $56
.const zpPayHi = $58
.const FIRST_INVERSE_CHAR = 192
.const FIGHT_SPLIT_ROW = 9
.const MAP_STORE = $e000
.const MAP_STORE_SCREEN = MAP_STORE + 9 * 320
.const MAP_STORE_COLOR = MAP_STORE_SCREEN + MAP_ROWS * 40
.const JOURNAL = MAP_STORE_COLOR + MAP_ROWS * 40
.const JOURNAL_LINES = 64
.const PAYOFF_ROWS = 30
.const MAX_OPTIONS = 24
.const payoffLo = $c800
.const payoffHi = payoffLo + PAYOFF_ROWS * MAX_OPTIONS
.const MAP_COLORS_SOURCE = $5000

.const SID = $d400
.const SID_VOLUME = SID + $18
.const VOICE_STRIDE = 7

.const SFX_MOVE = 0
.const SFX_SELECT = 1
.const SFX_HIT = 2
.const SFX_BITE = 3
.const SFX_DEATH = 4
.const SFX_DAWN = 5

.function sidFrequency(hertz) {
    .return round(hertz * 16777216 / 985248)
}

.macro PlaySfx(effect) {
    lda #effect
    jsr playSfx
}
