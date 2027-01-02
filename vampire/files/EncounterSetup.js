class EncounterSetup extends VampireBattle {
    constructor(hunt) {
        super();
        this.hunt = hunt;
        this.ruleset = hunt.ruleset;
        this.vampire = hunt.vampire;
        this.isNight = hunt.isNight();
        this.zombieCount = hunt.zombieCount;
        this.scareFightsLeft = hunt.scareFightsLeft;
        this.humanSide = hunt.humanSide;
        this.nextScene = hunt.vampireIsHuman() ? 'VampireMapScene' : 'MapScene';
        this.finishLabel = 'Back to the map';
    }

    hunterTeam() {
        return this.hunt.hunters;
    }

    fightingHunters() {
        return this.hunt.encounter.hunters;
    }

    finish(fight) {
        this.hunt.finishFight(fight);
    }
}
