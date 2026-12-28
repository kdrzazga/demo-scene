class HideoutFightScene extends BattleScene {
    constructor() {
        super('HideoutFightScene');
        this.victoryText = 'He is dead, and he said nothing';
        this.defeatText = 'Your guard is dead';
        this.accusationText = 'He throws down his daggers';
        this.continueLabel = 'Continue';
        this.mood = 'finalFight';
        this.usualGang = 4;
        this.warnedGang = 5;
    }

    createBattle() {
        this.sewers = this.registry.get('sewers');
        this.conspiracy = this.registry.get('conspiracy');
        const { fugitive, isFugitiveWarned, traitor } = this.conspiracy;
        const bestiary = new Bestiary();
        const leader = bestiary.createFugitive(fugitive);
        leader.hidesBehindOthers = true;
        if (!isFugitiveWarned) leader.surrenderBelow = leader.maxHp / 2;
        const gang = bestiary.createGroup('kobold', isFugitiveWarned ? this.warnedGang : this.usualGang);
        const battle = new Battle(this.sewers.livingGuards(), [...gang, leader], this.sewers.dice);
        battle.traitor = traitor;
        battle.playersGuard = traitor;
        return battle;
    }

    createStage() {
        this.prepareStage({ seed: 'hideout', journal: this.sewers.journal });
    }

    leaveBattlefield() {
        this.conspiracy.noticeHoldingBack(this.battle.witnesses);
        const endings = { defeat: this.conspiracy.endingAfterDeath(), victory: 'caseClosed' };
        if (this.battle.outcome === 'accusation') this.scene.start('AccusationScene', { isKoboldAlive: true });
        else this.scene.start('EndingScene', { endingKey: endings[this.battle.outcome] });
    }
}
