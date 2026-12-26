class SquadScene extends Phaser.Scene {
    constructor(key) {
        super(key);
        this.panelTop = 512;
        this.floorTop = 230;
        this.fieldTop = 262;
        this.guardRowX = { 1: 430, 2: 230 };
        this.monsterRowX = { 1: 830, 2: 1070 };
        this.columnGap = 70;
        this.enemyMarker = 0xf0705a;
        this.friendMarker = 0x9ed18a;
        this.phase = 'waiting';
    }

    prepareStage({ seed, shadeNumber = 0, journal = [] }) {
        new TextureFactory(this).createAll();
        new SewerBackdrop(this, 1280, this.floorTop, this.panelTop, seed, shadeNumber);
        new Vignette(this, { top: 46, bottom: this.panelTop, depth: 780 });
        this.add.rectangle(0, this.panelTop, 1280, 720 - this.panelTop, 0x111614).setOrigin(0).setStrokeStyle(2, 0x5a4630);
        this.fighterPanel = new FighterPanel(this, 24, this.panelTop + 16);
        this.actionBar = new ActionBar(this, 330, this.panelTop + 14);
        this.rollLog = new RollLog(this, 850, this.panelTop + 14, 410, 180, journal);
        this.input.on('pointerdown', (pointer, objectsOver) => {
            if (objectsOver.length === 0) this.hurryPlayback();
        });
    }

    showFighters(guards, monsters) {
        const handlers = {
            onClick: fighter => this.clickFighter(fighter),
            onHover: fighter => this.showInPanel(fighter),
            onLeave: () => this.showInPanel(this.fighterInFocus())
        };
        this.shownGuards = guards;
        this.shownMonsters = monsters;
        this.views = new Map([...guards, ...monsters].map(fighter => [fighter, new FighterView(this, fighter, handlers)]));
        this.arrangeFighters((view, x, y) => view.placeAt(x, y));
        this.animator = new BattleAnimator(this, this.views, new DiceView(this, 640, 270), new TurnOrderBar(this, 24, 1280), this.rollLog);
        new SoundSwitch(this, 812, 716);
    }

    arrangeFighters(place) {
        for (const row of [1, 2]) {
            const inRow = fighters => fighters.filter(fighter => fighter.row === row);
            this.arrangeLine(inRow(this.shownGuards), this.guardRowX[row], place);
            this.arrangeLine(inRow(this.shownMonsters), this.monsterRowX[row], place);
        }
    }

    arrangeLine(fighters, x, place) {
        const formation = new Formation(fighters);
        for (const fighter of fighters) {
            const offset = formation.isBehind(fighter) ? this.columnGap : 0;
            place(this.views.get(fighter), x + offset, this.fieldTop + formation.heightOf(fighter));
        }
    }

    showInPanel(fighter) {
        if (fighter) this.fighterPanel.show(fighter, this.views.get(fighter).shownHp, this.noteAbout(fighter));
    }

    noteAbout(fighter) {
        const conspiracy = this.registry.get('conspiracy');
        if (!conspiracy || !fighter.isGuard) return '';
        return fighter === conspiracy.traitor ? 'This is you' : `Mood: ${conspiracy.suspicion.moodOf(fighter)}`;
    }

    hurryPlayback() {
        if (this.phase === 'playing') this.animator.hurry();
    }

    switchRow(fighter) {
        if (!fighter.isGuard) return;
        fighter.switchRow();
        this.arrangeFighters((view, x, y) => view.slideTo(x, y));
    }

    markTargets(targets, color) {
        this.clearTargets();
        targets.forEach(target => this.views.get(target).setTargeted(true, color));
    }

    clearTargets() {
        this.views.forEach(view => view.setTargeted(false));
    }

    announce(text, color) {
        const styles = new TextStyles();
        this.add.text(640, 340, text, styles.make(40, color, { stroke: '#0a0f0d', strokeThickness: 8, align: 'center' }))
            .setOrigin(0.5).setDepth(1000);
    }
}
