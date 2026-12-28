class DuelScene extends BattleScene {
    constructor() {
        super('DuelScene');
        this.victoryText = 'He will not talk any more';
        this.defeatText = 'Nobody hears you fall';
        this.continueLabel = 'Continue';
        this.mood = 'finalFight';
    }

    createBattle() {
        this.sewers = this.registry.get('sewers');
        this.conspiracy = this.registry.get('conspiracy');
        const { traitor, fugitive } = this.conspiracy;
        const battle = new Battle([traitor], [new Bestiary().createFugitive(fugitive)], this.sewers.dice);
        battle.surprise(battle.monsters[0]);
        return battle;
    }

    createStage() {
        this.prepareStage({ seed: 'hideout', journal: this.sewers.journal });
    }

    leaveBattlefield() {
        this.conspiracy.isDuelWon = this.battle.outcome === 'victory';
        if (this.conspiracy.isDuelWon) this.scene.start('SewerScene', { isAfterDuel: true });
        else this.scene.start('EndingScene', { endingKey: this.conspiracy.endingAfterDeath() });
    }
}
