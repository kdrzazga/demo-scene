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
        battle.traitor = this.registry.get('conspiracy')?.traitor ?? null;
        return battle;
    }

    createStage() {
        const { chamber, journal } = this.sewers;
        this.prepareStage({ seed: `chamber-${chamber.number}`, shadeNumber: chamber.number, journal });
    }

    leaveBattlefield() {
        this.sewers.finishFight(this.battle);
        const changes = this.registry.get('conspiracy')?.noticeHoldingBack(this.battle.witnesses) ?? [];
        if (changes.length > 0) this.sewers.journal.push('Your colleagues bled while you held back. They have noticed.');
        this.scene.start('SewerScene', { isArriving: false });
    }
}
