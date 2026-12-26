class DragonScene extends BattleScene {
    constructor() {
        super('DragonScene');
        this.enemyRowX = { 1: 880, 3: this.rowX[3] };
    }

    createBattle() {
        const traitors = this.expedition.betray();
        const [dragon] = new Bestiary().createGroup('baron', 1);
        this.presentKeys = [dragon, ...traitors].map(fighter => fighter.key);
        return new DragonBattle(
            this.expedition.livingHeroes(), dragon, traitors, this.expedition.dice, this.expedition.hasSpottedRings);
    }

    async openFight() {
        const dialogues = new Dialogues();
        this.backdrop.addTreasure(930, 470);
        this.battle.traitors.forEach(traitor => this.views.get(traitor).faceRight());
        this.addCrossfireNote();
        this.arrangingPrompt = this.battle.isCrossfire()
            ? 'Crossfire! Only the 2nd row can reach the dwarves.'
            : 'The dragon! Click a mercenary to change rows.';
        this.showInPanel(this.fighterInFocus());
        this.rollLog.add('A red dragon lies on a mountain of gold.');
        this.soundBoard.play('roar');
        if (this.expedition.isBurntOnEntry()) {
            await this.playSuddenFire();
            if (this.battle.outcome) return this.showOutcome();
        }
        await new DialogueBox(this).play(dialogues.linesFor(dialogues.betrayal, this.presentKeys));
        this.offerArranging();
    }

    async playSuddenFire() {
        this.startPlaying();
        this.rollLog.add('He was not asleep. Fire fills the cave before anyone can move!');
        for (const event of this.battle.breatheSuddenly()) await this.animator.play(event);
        this.showInPanel(this.fighterInFocus());
    }

    addCrossfireNote() {
        const styles = new TextStyles();
        this.crossfireNote = this.add.text(640, 54,
            'CROSSFIRE: dwarves shoot with advantage, saves against fire at -2', styles.make(15, styles.red, {
                stroke: '#120c08', strokeThickness: 4
            })).setOrigin(0.5).setDepth(700).setVisible(this.battle.isCrossfire());
    }

    refreshCrossfireNote() {
        if (!this.crossfireNote.visible || this.battle.isCrossfire()) return;
        this.crossfireNote.setVisible(false);
        this.rollLog.add('The crossfire is over.');
    }

    offerActions() {
        this.refreshCrossfireNote();
        super.offerActions();
    }

    showVictory() {
        this.refreshCrossfireNote();
        this.phase = 'finished';
        this.showBanner('The dragon is dead', new TextStyles().gold);
        this.offerEnding(this.describeSurvivors(), 'baronDead');
    }

    showDefeat() {
        this.phase = 'finished';
        this.showBanner('The mercenaries are dead', new TextStyles().red);
        this.offerEnding('The dragon goes back to counting his gold.', 'nextTeam');
    }
}
