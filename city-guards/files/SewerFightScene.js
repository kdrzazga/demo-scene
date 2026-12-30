class SewerFightScene extends BattleScene {
    constructor() {
        super('SewerFightScene');
        this.victoryText = 'The chamber is clear';
        this.continueLabel = 'Continue';
    }

    createBattle() {
        this.sewers = this.registry.get('sewers');
        const battle = new Battle(this.sewers.livingGuards(), this.sewers.chamber.monsters, this.sewers.dice);
        battle.allowsRetreat = true;
        this.conspiracy = this.registry.get('conspiracy');
        if (this.conspiracy) {
            battle.traitor = this.conspiracy.traitor;
            battle.playersGuard = this.conspiracy.traitor;
            this.defeatText = 'Your guard is dead';
        }
        return battle;
    }

    createStage() {
        const { chamber, journal } = this.sewers;
        this.prepareStage({ seed: `chamber-${chamber.number}`, shadeNumber: chamber.number, journal });
    }

    leaveBattlefield() {
        this.sewers.finishFight(this.battle);
        if (this.conspiracy && !this.conspiracy.isActive()) {
            this.scene.start('EndingScene', { endingKey: this.conspiracy.endingAfterDeath() });
            return;
        }
        const changes = this.conspiracy?.noticeHoldingBack(this.battle.witnesses) ?? [];
        if (changes.length > 0) this.sewers.journal.push('Your colleagues bled while you held back. They have noticed.');
        this.scene.start('SewerScene', { isArriving: false });
    }
}
