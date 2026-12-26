class TitleScene extends Phaser.Scene {
    constructor() {
        super('TitleScene');
        this.footLine = 580;
        this.figureMetres = 2.1;
        this.instructions = 'Click or press Space to go on. In fights, click marked figures to choose them, '
            + 'and empty space to speed up the dice.\nThe dead stay dead. M turns the sound off.';
    }

    create() {
        const styles = new TextStyles();
        new TextureFactory(this).createAll();
        this.soundBoard = new SoundBoard(this);
        this.stage = this.add.container(0, 0);
        this.street = new StreetBackdrop(this, this.stage, 720, true);
        this.street.slideLid(true);
        this.addEyes(this.street.grateX, this.street.grateY);
        this.addSquad();
        new Vignette(this, { top: 0, bottom: 720, depth: 50 });
        this.add.text(640, 96, 'CITY GUARDS', styles.make(78, styles.gold, { stroke: '#120c08', strokeThickness: 12 })).setOrigin(0.5).setDepth(60);
        this.add.text(640, 162, 'Ten guards, one town, and something under the grate.', styles.make(22, styles.pale, {
            fontStyle: 'italic', stroke: '#120c08', strokeThickness: 5
        })).setOrigin(0.5).setDepth(60);
        this.addButton(500, 'Start the story', () => this.scene.start('AttackScene'));
        this.addButton(780, 'Skip to Part II', () => this.skipToPartTwo());
        this.add.text(640, 684, this.instructions, styles.make(14, styles.pale, { align: 'center', lineSpacing: 4, stroke: '#120c08', strokeThickness: 3 }))
            .setOrigin(0.5).setDepth(60);
        new SoundSwitch(this, 1264, 712);
        new Ambience(this, this.soundBoard).start('title');
        this.cameras.main.fadeIn(1200);
    }

    addButton(x, label, onClick) {
        const button = new Button(this, x, 630, 260, 42, label, onClick);
        button.background.setDepth(61);
        button.text.setDepth(62);
    }

    addSquad() {
        [['olaf', 170, false], ['elandor', 310, false], ['teksasu', 850, true], ['jerzy', 990, true]].forEach(([look, x, isFacingLeft]) =>
            new Actor(this, this.stage, { look, x, y: this.footLine, metres: this.figureMetres, isFacingLeft }));
    }

    addEyes(x, y) {
        const eyes = [-13, 13].map(offset => this.add.ellipse(x + offset, y - 2, 13, 7, 0xffd23c).setAlpha(0));
        this.stage.add(eyes);
        this.tweens.add({ targets: eyes, alpha: 1, duration: 600, hold: 1700, yoyo: true, repeat: -1, delay: 1800, repeatDelay: 3600 });
    }

    skipToPartTwo() {
        const caseFile = new CaseFile();
        caseFile.condemn(Phaser.Math.RND.pick(caseFile.suspects).key);
        caseFile.hasRunOut = true;
        caseFile.hasChased = true;
        this.registry.set('caseFile', caseFile);
        this.scene.start('DealScene');
    }
}
