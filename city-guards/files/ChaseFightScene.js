class ChaseFightScene extends BattleScene {
    constructor() {
        super('ChaseFightScene');
        this.victoryText = 'The way is clear';
        this.defeatText = 'The squad is knocked out';
        this.continueLabel = 'Continue';
    }

    createBattle() {
        const dice = new Dice();
        this.chase = new Chase(dice);
        this.registry.set('chase', this.chase);
        return new Battle(this.chase.guards, this.chase.rollMonsters(), dice);
    }

    createStage() {
        super.createStage();
        const styles = new TextStyles();
        const { released } = this.registry.get('caseFile');
        const heading = this.add.text(640, 160, `${released.name} is gone, but something else is here.`,
            styles.make(26, styles.pale, { stroke: '#0a0f0d', strokeThickness: 6 })).setOrigin(0.5).setDepth(1000);
        this.tweens.add({ targets: heading, alpha: 0, delay: 3200, duration: 900, onComplete: () => heading.destroy() });
    }

    leaveBattlefield() {
        const isWon = this.battle.outcome === 'victory';
        this.chase.regroup();
        this.registry.get('caseFile').chaseEnding = isWon ? 'gas' : 'beaten';
        this.scene.start(isWon ? 'GasScene' : 'AftermathScene');
    }
}
