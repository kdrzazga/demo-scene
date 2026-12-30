class TavernStage extends Phaser.Scene {
    constructor(key) {
        super(key);
        this.panelTop = 512;
        this.chosenColor = 0x9ed18a;
    }

    createRoom(heroes, plateCount, logLines) {
        const styles = new TextStyles();
        this.styles = styles;
        this.phase = 'waiting';
        new TextureFactory(this).createAll();
        this.backdrop = new TavernBackdrop(this, plateCount);
        this.addGuest('innkeeper', 170, 330);
        this.backdrop.paintCounter(20, 300);
        this.addGuest('oldMiner', 1130, 385);
        this.addGuest('oldMiner', 1215, 400);
        this.add.text(640, 26, 'The tavern at the foot of the hill', styles.make(22, styles.gold)).setOrigin(0.5);
        this.add.rectangle(0, this.panelTop, 1280, 720 - this.panelTop, 0x17110c).setOrigin(0).setStrokeStyle(2, 0x5a4630);
        this.heroPanel = new RecruitPanel(this, 24, this.panelTop + 18);
        this.actionBar = new ActionBar(this, 330, this.panelTop + 14);
        this.rollLog = new RollLog(this, 850, this.panelTop + 14, 410, 180, logLines);
        this.dialogues = new Dialogues();
        this.soundBoard = new SoundBoard(this);
        new SoundSwitch(this, 812, 716);
        new Ambience(this, this.soundBoard).start('tavern');
        this.createViews(heroes);
    }

    addGuest(look, x, y) {
        new TextureFactory(this).addFigure(look, x, y, 0.68).setFlipX(x > 640).setDepth(look === 'innkeeper' ? 0 : y);
    }

    createViews(heroes) {
        const handlers = {
            onClick: hero => this.clickHero(hero),
            onHover: hero => this.heroPanel.show(hero, hero.hp),
            onLeave: () => {}
        };
        this.views = new Map(heroes.map(hero => [hero, new FighterView(this, hero, handlers)]));
        heroes.forEach((hero, index) => {
            const view = this.views.get(hero);
            view.showHp(hero.hp);
            view.placeAt(90 + index * 118, index % 2 === 0 ? 440 : 484);
        });
        if (heroes.length > 0) this.heroPanel.show(heroes[0], heroes[0].hp);
    }

    async talk(script) {
        this.phase = 'talking';
        this.actionBar.clear();
        await new DialogueBox(this).play(this.dialogues.allLines(script));
    }
}
