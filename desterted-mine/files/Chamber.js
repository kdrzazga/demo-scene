class Chamber {
    constructor(number, isLast) {
        this.number = number;
        this.isLast = isLast;
        this.monsterRoll = null;
        this.trapRoll = null;
        this.hasTrap = false;
        this.monsters = [];
        this.isSearched = false;
        this.isLightTried = false;
        this.isLit = false;
        this.lightDifficulty = 10;
        this.isFlooded = false;
        this.isOgreLair = false;
        this.isBodySearched = false;
        this.isOgreRisen = false;
        this.isGoldSought = false;
        this.hasStalactite = false;
    }

    tryToLight(bearer, dice) {
        const check = dice.check(bearer.arcana, this.lightDifficulty);
        this.isLightTried = true;
        this.isLit = check.isSuccess;
        return check;
    }

    livingMonsters() {
        return this.monsters.filter(monster => monster.isAlive());
    }

    monsterUnderStalactite() {
        return this.hasStalactite ? this.livingMonsters().pop() ?? null : null;
    }

    hasMonsters() {
        return this.livingMonsters().length > 0;
    }
}
