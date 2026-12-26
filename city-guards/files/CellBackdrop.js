class CellBackdrop {
    constructor(scene, stage, bottom) {
        this.scene = scene;
        this.stage = stage;
        this.width = 1280;
        this.bottom = bottom;
        this.floorTop = 392;
        this.random = new Phaser.Math.RandomDataGenerator(['cell']);
        this.graphics = scene.add.graphics();
        stage.add(this.graphics);
        this.paintStones();
        this.paintFloor();
        this.paintBars(650);
        this.paintBunk(560);
        this.addTorch(120);
    }

    paintStones() {
        this.graphics.fillStyle(0x16151a).fillRect(0, 0, this.width, this.floorTop);
        for (let row = 0; row < 10; row++) {
            for (let x = row % 2 * -45; x < this.width; x += 90) {
                this.graphics.fillStyle(this.random.pick([0x34323a, 0x3a3840, 0x2f2d35, 0x3f3c44])).fillRect(x + 1, row * 40 + 1, 88, 38);
            }
        }
    }

    paintFloor() {
        this.graphics.fillStyle(0x3a3630).fillRect(0, this.floorTop, this.width, this.bottom - this.floorTop);
        for (let straw = 0; straw < 160; straw++) {
            const x = this.random.between(660, this.width);
            const y = this.random.between(this.floorTop + 8, this.bottom - 6);
            this.graphics.lineStyle(2, 0xb09a54, 0.6).lineBetween(x, y, x + this.random.between(-16, 16), y + this.random.between(-4, 4));
        }
    }

    paintBars(x) {
        this.graphics.fillStyle(0x0c0c0e).fillRect(x - 8, 0, 16, this.floorTop + 24);
        this.graphics.fillStyle(0x55595f).fillRect(x - 4, 0, 5, this.floorTop + 24);
        for (const y of [90, 220, 350]) this.graphics.fillStyle(0x55595f).fillRect(x - 12, y, 24, 8);
    }

    paintBunk(x) {
        this.graphics.fillStyle(0x4a3424).fillRect(x - 60, 372, 120, 12).fillRect(x - 52, 384, 8, 34).fillRect(x + 44, 384, 8, 34);
        this.graphics.fillStyle(0xc8a860).fillEllipse(x - 18, 366, 34, 16);
        this.graphics.fillStyle(0x7a8a94).fillRect(x + 14, 350, 18, 22);
    }

    addTorch(x) {
        this.graphics.fillStyle(0x4a3424).fillRect(x - 4, 176, 8, 42);
        const glow = this.scene.add.circle(x, 164, 130, 0xffa040, 0.12).setBlendMode(Phaser.BlendModes.ADD);
        const flame = this.scene.add.ellipse(x, 164, 16, 32, 0xffc45a);
        this.stage.add([glow, flame]);
        this.scene.tweens.add({ targets: [glow, flame], scaleX: 1.12, scaleY: 1.18, duration: 340, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
}
