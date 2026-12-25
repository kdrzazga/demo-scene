class TitleScene extends Phaser.Scene {
    constructor() {
        super('TitleScene');
        this.horizon = 470;
        this.instructions = 'Click the buttons to act, and marked figures to choose them. '
            + 'Click empty space to speed up the dice.\nThe dead stay dead. M turns the sound off.';
    }

    create() {
        const styles = new TextStyles();
        const soundBoard = new SoundBoard(this);
        const textures = new TextureFactory(this);
        textures.createAll();
        this.paintNight();
        this.paintHill();
        this.paintEntrance(640, 520);
        textures.addFigure('durgin', 480, 566, 1.15);
        textures.addFigure('tolek', 800, 566, 1.05).setFlipX(true);
        this.add.text(640, 120, 'DESERTED MINE', styles.make(76, styles.gold, { stroke: '#120c08', strokeThickness: 12 })).setOrigin(0.5);
        this.add.text(640, 186, 'Brave people wanted. Easy work, good pay.', styles.make(22, styles.pale, {
            fontStyle: 'italic', stroke: '#120c08', strokeThickness: 5
        })).setOrigin(0.5);
        new Button(this, 640, 622, 260, 42, 'Go to the tavern', () => this.scene.start('TavernScene'));
        this.add.text(640, 676, this.instructions, styles.make(14, styles.dim, { align: 'center', lineSpacing: 4 })).setOrigin(0.5);
        new SoundSwitch(this, 1264, 712);
        new Ambience(this, soundBoard).start('story');
        this.cameras.main.fadeIn(1200);
    }

    paintNight() {
        const sky = this.add.graphics();
        sky.fillGradientStyle(0x0c1020, 0x0c1020, 0x4a2a34, 0x4a2a34, 1).fillRect(0, 0, 1280, this.horizon);
        const random = new Phaser.Math.RandomDataGenerator(['title']);
        for (let star = 0; star < 110; star++) {
            sky.fillStyle(0xfff8e8, random.realInRange(0.2, 0.9)).fillCircle(random.between(0, 1280), random.between(0, 330), random.realInRange(0.6, 1.8));
        }
        sky.fillStyle(0xf0e6c8).fillCircle(1060, 110, 36);
        sky.fillStyle(0x141628).fillCircle(1046, 102, 32);
    }

    paintHill() {
        const hill = this.add.graphics();
        hill.fillStyle(0x1c1a26).fillTriangle(-100, this.horizon, 240, 250, 640, this.horizon).fillTriangle(700, this.horizon, 1080, 270, 1420, this.horizon);
        hill.fillStyle(0x14121c).fillRect(190, 214, 26, 70).fillRect(216, 240, 62, 40).fillRect(278, 200, 28, 84);
        hill.fillTriangle(190, 214, 190, 198, 206, 214).fillTriangle(306, 200, 306, 184, 290, 200);
        hill.fillStyle(0x2a2119).fillEllipse(640, 540, 1000, 400);
        hill.fillStyle(0x1b150f).fillRect(0, 540, 1280, 180);
        const random = new Phaser.Math.RandomDataGenerator(['hill']);
        for (let stone = 0; stone < 90; stone++) {
            hill.fillStyle(random.pick([0x3a2e22, 0x15100b]), 0.7);
            hill.fillEllipse(random.between(250, 1030), random.between(400, 600), random.between(14, 50), random.between(6, 18));
        }
    }

    paintEntrance(x, y) {
        const entrance = this.add.graphics();
        entrance.fillStyle(0x050302).fillRect(x - 76, y - 126, 152, 170);
        entrance.fillStyle(0x5a3d22).fillRect(x - 96, y - 150, 192, 24).fillRect(x - 92, y - 128, 20, 176).fillRect(x + 72, y - 128, 20, 176);
        entrance.lineStyle(5, 0x6a6258).lineBetween(x - 24, y + 44, x - 60, y + 78).lineBetween(x + 24, y + 44, x + 60, y + 78);
        const eyes = [this.add.ellipse(x - 14, y - 44, 11, 6, 0xffc83c), this.add.ellipse(x + 14, y - 44, 11, 6, 0xffc83c)];
        eyes.forEach(eye => eye.setAlpha(0));
        this.tweens.add({ targets: eyes, alpha: 1, duration: 700, hold: 1500, yoyo: true, repeat: -1, delay: 2500, repeatDelay: 4200 });
        const glow = this.add.circle(x - 82, y - 116, 86, 0xffa040, 0.16).setBlendMode(Phaser.BlendModes.ADD);
        this.add.ellipse(x - 82, y - 116, 12, 18, 0xffc860);
        this.tweens.add({ targets: glow, scale: 1.14, duration: 420, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
}
