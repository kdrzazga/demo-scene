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
        this.nextPainters = {
            castle: () => this.paintRestoredCastle(),
            bottle: () => this.paintBottle()
        };
    }

    create({ ending }) {
        this.styles = new TextStyles();
        this.expedition = this.registry.get('expedition');
        const story = new Epilogue(this.expedition).compose(ending);
        new TextureFactory(this).createAll();
        this.backdrop = new CaveBackdrop(this, 1280, 180, this.textTop, `ending-${ending}`);
        this.painters[ending]();
        this.picture = [...this.children.list];
        this.add.rectangle(0, this.textTop, 1280, 720 - this.textTop, 0x17110c).setOrigin(0).setStrokeStyle(2, 0x5a4630);
        this.add.text(640, 40, story.title, this.styles.make(38, this.styles.gold, { stroke: '#120c08', strokeThickness: 8 })).setOrigin(0.5);
        this.cameras.main.fadeIn(900);
        new SoundSwitch(this, 1264, 536);
        new Ambience(this, new SoundBoard(this)).start('story');
        this.tellStory(story);
    }

    async tellStory({ lines, turningLine, nextPicture }) {
        const shown = this.add.text(640, this.textTop + 16, '', this.styles.make(17, this.styles.pale, {
            align: 'center', lineSpacing: 5, wordWrap: { width: 1160 }
        })).setOrigin(0.5, 0);
        const hint = this.add.text(1264, 706, 'click to go on', this.styles.make(12, this.styles.dim)).setOrigin(1, 1);
        for (let count = 1; count <= lines.length; count++) {
            shown.setText(lines.slice(0, count));
            if (lines[count - 1] === turningLine) this.changePicture(nextPicture);
            await this.waitForClick();
        }
        hint.destroy();
        new Button(this, 640, 698, 238, 30, 'New game', () => this.beginAnew());
    }

    changePicture(nextPicture) {
        this.tweens.killTweensOf(this.picture);
        this.picture.forEach(part => part.destroy());
        this.nextPainters[nextPicture]();
        this.cameras.main.flash(700, 20, 14, 10);
    }

    paintRestoredCastle() {
        new RestoredCastleBackdrop(this, this.textTop, 2).graphics.setDepth(-10);
        const ogre = this.expedition.livingHeroes().filter(hero => hero.isServant);
        [...this.expedition.survivors(), ...ogre].forEach((hero, index) =>
            this.addFigure(hero.look, 130 + index * 118, index % 2 === 0 ? 430 : 480, hero.isServant ? 1.15 : 0.85));
    }

    paintBottle() {
        const room = this.add.graphics().setDepth(-10);
        room.fillGradientStyle(0x1a120d, 0x1a120d, 0x3a2618, 0x3a2618, 1).fillRect(0, 0, 1280, this.textTop);
        room.lineStyle(3, 0x120c08, 0.8);
        for (let x = 80; x < 1280; x += 120) room.lineBetween(x, 0, x, 400);
        const glow = this.add.circle(930, 300, 190, 0xffb050, 0.13).setDepth(-9).setBlendMode(Phaser.BlendModes.ADD);
        this.tweens.add({ targets: glow, alpha: 0.6, duration: 700, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
        this.addFigure('necromancer', 400, 440, 2.4).setAngle(16).setDepth(-8);
        const table = this.add.graphics().setDepth(-7);
        table.fillStyle(0x5a3d22).fillRect(150, 400, 980, 34).fillStyle(0x3e2916).fillRect(150, 434, 980, this.textTop - 434);
        table.fillStyle(0xe8dcc0).fillRect(918, 340, 24, 60).fillStyle(0xffd070).fillEllipse(930, 324, 14, 28);
        this.paintVodka(this.add.graphics().setDepth(-6), 690, 402);
        this.paintGlass(this.add.graphics().setDepth(-6), 800, 402);
    }

    paintVodka(bottle, x, bottom) {
        const bodyTop = bottom - 190;
        bottle.fillStyle(0xb8d8e0, 0.28).fillRoundedRect(x - 42, bodyTop, 84, 190, 12).fillRect(x - 15, bodyTop - 70, 30, 76);
        bottle.fillStyle(0xe4f4f8, 0.6).fillRoundedRect(x - 38, bottom - 95, 76, 91, { tl: 0, tr: 0, bl: 9, br: 9 });
        bottle.lineStyle(3, 0xffffff, 0.8).lineBetween(x - 38, bottom - 95, x + 38, bottom - 95);
        bottle.lineStyle(3, 0xd8ecf2, 0.7).strokeRoundedRect(x - 42, bodyTop, 84, 190, 12);
        bottle.lineBetween(x - 15, bodyTop, x - 15, bodyTop - 70).lineBetween(x + 15, bodyTop, x + 15, bodyTop - 70);
        bottle.lineBetween(x - 15, bodyTop - 70, x + 15, bodyTop - 70);
        bottle.fillStyle(0xf2ead8).fillRect(x - 36, bottom - 150, 72, 44).fillStyle(0xa82a22).fillRect(x - 36, bottom - 150, 72, 7);
        this.add.text(x, bottom - 125, 'WÓDKA', this.styles.make(16, '#a82a22')).setOrigin(0.5).setDepth(-5);
        bottle.fillStyle(0xa82a22).fillRoundedRect(x + 56, bottom - 12, 30, 12, 3);
    }

    paintGlass(glass, x, bottom) {
        glass.fillStyle(0xe4f4f8, 0.55).fillRect(x - 15, bottom - 16, 30, 14);
        glass.lineStyle(3, 0xd8ecf2, 0.8).lineBetween(x - 19, bottom - 44, x - 15, bottom).lineBetween(x + 19, bottom - 44, x + 15, bottom).lineBetween(x - 15, bottom, x + 15, bottom);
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
