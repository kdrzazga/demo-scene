class FightSetup extends VampireBattle {
    constructor() {
        super();
        this.ruleset = new Ruleset('new');
        const characters = new CharacterCatalog(this.ruleset);
        this.hunters = characters.hunters.map(profile => new Combatant(profile));
        this.vampire = new Combatant(characters.vampire);
        this.fightingKeys = new Set(this.hunters.map(hunter => hunter.key));
        this.isNight = true;
        this.zombieCount = 0;
        this.scareFightsLeft = 1;
        this.maxZombies = 3;
        this.humanSide = 'hunters';
        this.nextScene = 'FightSetupScene';
        this.finishLabel = 'Back to preparation';
    }

    finish() {}

    hunterTeam() {
        return this.hunters;
    }

    fightingHunters() {
        return this.hunters.filter(hunter => hunter.isAlive() && this.fightingKeys.has(hunter.key));
    }

    toggleHunter(hunter) {
        if (this.fightingKeys.has(hunter.key)) {
            this.fightingKeys.delete(hunter.key);
        } else {
            this.fightingKeys.add(hunter.key);
        }
    }

    switchSide() {
        this.humanSide = this.humanSide === 'hunters' ? 'vampire' : 'hunters';
    }

    cycleZombies() {
        this.zombieCount = (this.zombieCount + 1) % (this.maxZombies + 1);
    }

    canStart() {
        return this.vampire.isAlive() && this.fightingHunters().length > 0;
    }

    restoreAll() {
        for (const combatant of [...this.hunters, this.vampire]) {
            combatant.restore();
        }
    }
}
