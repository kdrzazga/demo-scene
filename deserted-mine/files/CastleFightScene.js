class CastleFightScene extends BattleScene {
    constructor() {
        super('CastleFightScene');
        this.arrangingPrompt = 'Rats! Click a mercenary to change rows.';
        this.victoryText = 'The cellar is quiet';
        this.hints = [
            'The 1st row fights hand to hand and takes the bites. Shooters are safer in the 2nd.',
            'In your turn a weapon is already chosen, so click a marked enemy. The buttons change the weapon or use an ability.',
            'Click empty space to speed up the dice.'
        ];
    }

    createBattle() {
        const rats = new Bestiary().createGroup('rats', 1);
        return new Battle(this.expedition.livingHeroes(), rats, this.expedition.dice);
    }

    openFight() {
        this.hints.forEach(hint => this.rollLog.add(hint));
        this.offerArranging();
    }

    leaveBattlefield() {
        this.expedition.castleProgress = 2;
        this.scene.start('CastleScene');
    }
}
