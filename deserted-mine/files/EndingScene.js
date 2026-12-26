class EndingScene extends Phaser.Scene {
    constructor() {
        super('EndingScene');
        this.textTop = 512;
        this.painters = {
            goodOldDays: () => this.paintGoodOldDays(),
            baronDead: () => this.paintBaronDead(),
            nextTeam: () => this.paintNextTeam(),
            statues: () => this.paintStatues()
        };
    }

    create({ ending }) {
        this.styles = new TextStyles();
        this.expedition = this.registry.get('expedition');
        const { title, lines } = new Epilogue(this.expedition).compose(ending);
        new TextureFactory(this).createAll();
        this.backdrop = new CaveBackdrop(this, 1280, 180, this.textTop, `ending-${ending}`);
        this.painters[ending]();
        this.add.rectangle(0, this.textTop, 1280, 720 - this.textTop, 0x17110c).setOrigin(0).setStrokeStyle(2, 0x5a4630);
        this.add.text(640, 40, title, this.styles.make(38, this.styles.gold, { stroke: '#120c08', strokeThickness: 8 })).setOrigin(0.5);
        this.cameras.main.fadeIn(900);
        new SoundSwitch(this, 1264, 536);
        new Ambience(this, new SoundBoard(this)).start('story');
        this.tellStory(lines);
    }

    async tellStory(lines) {
        const shown = this.add.text(640, this.textTop + 16, '', this.styles.make(17, this.styles.pale, {
            align: 'center', lineSpacing: 5, wordWrap: { width: 1160 }
        })).setOrigin(0.5, 0);
        const hint = this.add.text(1264, 706, 'click to go on', this.styles.make(12, this.styles.dim)).setOrigin(1, 1);
        for (let count = 1; count <= lines.length; count++) {
            shown.setText(lines.slice(0, count));
            await this.waitForClick();
        }
        hint.destroy();
        new Button(this, 640, 698, 238, 30, 'New game', () => this.beginAnew());
    }

    waitForClick() {
        return new Promise(resolve => this.input.once('pointerdown', () => resolve()));
    }

    beginAnew() {
        this.registry.remove('expedition');
        this.scene.start(this.registry.get('canChooseBranch') ? 'EntranceScene' : 'TitleScene');
    }

    addFigure(look, x, y, scale) {
        return new TextureFactory(this).addFigure(look, x, y, scale).setDepth(y);
    }

    paintGoodOldDays() {
        this.backdrop.addTreasure(640, 420);
        this.paintPaw(640, 380);
    }

    paintPaw(x, y) {
        const paw = this.add.graphics();
        const red = 0xb5281e;
        const dark = 0x6f1512;
        paw.lineStyle(92, red).lineBetween(x - 420, y - 190, x - 90, y - 30);
        paw.lineStyle(10, dark).lineBetween(x - 420, y - 150, x - 110, y + 2);
        paw.fillStyle(red).fillEllipse(x - 50, y - 6, 200, 116);
        const toes = [
            { offsetX: 50, offsetY: -38, ring: 0xff2a3a },
            { offsetX: 74, offsetY: 4, ring: 0x2ad06a },
            { offsetX: 48, offsetY: 44, ring: 0x3a7aff }
        ];
        for (const { offsetX, offsetY, ring } of toes) {
            const toeX = x + offsetX;
            const toeY = y + offsetY;
            paw.fillStyle(red).fillEllipse(toeX, toeY, 130, 38);
            paw.fillStyle(0xe6d6b0).fillTriangle(toeX + 52, toeY - 13, toeX + 52, toeY + 13, toeX + 108, toeY + 10);
            paw.lineStyle(9, 0xe8b64c).lineBetween(toeX + 6, toeY - 19, toeX + 6, toeY + 19);
            const gem = this.add.circle(toeX + 6, toeY - 8, 10, ring).setStrokeStyle(2, 0xfff8e8);
            this.tweens.add({ targets: gem, scale: 1.25, duration: 900, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        }
    }

    paintBaronDead() {
        this.backdrop.addTreasure(800, 450);
        this.addFigure('baron', 820, 440, 2.2).setFlipX(true).setTint(0x8a6a62).setAngle(-14);
        const survivors = this.expedition.livingMercenaries();
        survivors.forEach((hero, index) => this.addFigure(hero.look, 160 + index * 105, index % 2 === 0 ? 430 : 470, 0.9));
    }

    paintNextTeam() {
        this.paintNoticeBoard(210, 300);
        const count = this.expedition.fallenCount();
        for (let index = 0; index < count; index++) {
            this.addFigure('skeleton', 480 + index * 105, index % 2 === 0 ? 400 : 460, 0.9).setFlipX(true);
        }
    }

    paintNoticeBoard(x, y) {
        const board = this.add.graphics();
        board.fillStyle(0x4a3420).fillRect(x - 6, y + 60, 12, 130).fillRect(x - 120, y - 80, 240, 150);
        board.fillStyle(0xd9c79a).fillRect(x - 86, y - 62, 172, 114);
        board.fillStyle(0x7a2f22).fillCircle(x, y - 54, 5);
        this.add.text(x, y, 'BRAVE PEOPLE\nWANTED\nagain', this.styles.make(19, '#3a2716', { align: 'center' })).setOrigin(0.5);
    }

    paintStatues() {
        const statues = this.expedition.livingHeroes();
        statues.forEach((hero, index) =>
            this.addFigure(hero.look, 260 + index * 120, index % 2 === 0 ? 410 : 465, 0.95).setTint(0x77777f));
        this.addFigure('basilisk', 1120, 440, 1.25).setFlipX(true);
    }
}
