class StoryScene extends Phaser.Scene {
    constructor(key) {
        super(key);
        this.panelTop = 512;
        this.footLine = 462;
    }

    prepareStory() {
        new TextureFactory(this).createAll();
        this.soundBoard = new SoundBoard(this);
        this.ambience = new Ambience(this, this.soundBoard);
        this.styles = new TextStyles();
        this.stage = this.add.container(0, 0);
        new Vignette(this, { top: 0, bottom: this.panelTop, depth: 490 });
        this.curtain = this.add.rectangle(0, 0, 1280, this.panelTop, 0x050706).setOrigin(0).setDepth(500);
        this.caption = this.add.text(640, 240, '', this.styles.make(26, this.styles.pale, {
            align: 'center', wordWrap: { width: 900 }, lineSpacing: 10
        })).setOrigin(0.5).setDepth(501);
        this.dialogue = new DialogueBox(this, this.panelTop);
        new SoundSwitch(this, 1220, 536);
    }

    wait(duration) {
        return new Promise(resolve => this.time.delayedCall(duration, resolve));
    }

    fade(targets, alpha) {
        return new Promise(resolve => this.tweens.add({ targets, alpha, duration: 450, onComplete: resolve }));
    }

    async changePlace(captionText, buildPlace) {
        await this.fade(this.curtain, 1);
        this.stage.each(child => this.tweens.killTweensOf(child));
        this.stage.removeAll(true);
        this.tweens.killTweensOf(this.stage);
        this.stage.setScale(1).setPosition(0, 0);
        this.caption.setText(captionText).setAlpha(0);
        await this.fade(this.caption, 1);
        buildPlace();
        await this.dialogue.waitForClick();
        await this.fade([this.caption, this.curtain], 0);
    }

    moveCloser(x, y, zoom) {
        const left = Phaser.Math.Clamp(640 - x * zoom, 1280 - 1280 * zoom, 0);
        const top = Phaser.Math.Clamp(this.panelTop / 2 - y * zoom, this.panelTop - this.panelTop * zoom, 0);
        return new Promise(resolve => this.tweens.add({
            targets: this.stage, x: left, y: top, scale: zoom, duration: 900, ease: 'Sine.easeInOut', onComplete: resolve
        }));
    }

    enterGuardhouse() {
        this.ambience.start('guardhouse');
        return new GuardhouseBackdrop(this, this.stage, this.panelTop);
    }

    enterStreet(isNight) {
        this.ambience.start(isNight ? 'night' : 'day');
        return new StreetBackdrop(this, this.stage, this.panelTop, isNight);
    }

    enterAlley() {
        this.ambience.start('night');
        return new AlleyBackdrop(this, this.stage, this.panelTop);
    }

    enterCell() {
        this.ambience.start('cell');
        return new CellBackdrop(this, this.stage, this.panelTop);
    }

    enterCourt() {
        this.ambience.start('court');
        return new CourtBackdrop(this, this.stage, this.panelTop);
    }

    enterSewer(seed) {
        this.ambience.start('sewer');
        this.stage.setDepth(10);
        return new SewerBackdrop(this, 1280, this.floorTop, this.panelTop, seed);
    }

    addActor(look, x, settings = {}) {
        return new Actor(this, this.stage, { look, x, y: this.footLine, ...settings });
    }
}
