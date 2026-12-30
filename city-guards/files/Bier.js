class Bier {
    constructor(scene, stage) {
        this.scene = scene;
        this.stage = stage;
        this.left = 480;
        this.right = 790;
        this.top = 390;
        this.bottom = 488;
        this.graphics = scene.add.graphics();
        stage.add(this.graphics);
        this.paintCloth();
        this.paintFlowers();
        [this.left - 32, this.right + 32].forEach(x => this.addCandle(x));
    }

    paintCloth() {
        const width = this.right - this.left;
        this.graphics.fillStyle(0xf0ead8).fillRect(this.left, this.top, width, 22);
        this.graphics.fillStyle(0xcfc8b4).fillRect(this.left, this.top + 22, width, this.bottom - this.top - 22);
        this.graphics.lineStyle(2, 0xb0a890);
        for (let x = this.left + 26; x < this.right; x += 29) this.graphics.lineBetween(x, this.top + 26, x - 4, this.bottom);
        this.graphics.fillStyle(0xf0ead8).fillRoundedRect(this.left + 60, this.top - 8, 74, 20, 8);
    }

    paintFlowers() {
        const petals = [0xd84a5a, 0xf0d060, 0xffffff, 0xa070d0];
        for (let index = 0; index < 10; index++) {
            const x = this.left + 18 + index * 30;
            const y = this.top + 34 + index % 2 * 9;
            this.graphics.fillStyle(0x4a7a3a).fillEllipse(x, y + 7, 22, 7);
            this.graphics.fillStyle(petals[index % petals.length]).fillCircle(x - 4, y, 4).fillCircle(x + 4, y, 4).fillCircle(x, y - 4, 4).fillCircle(x, y + 4, 4);
            this.graphics.fillStyle(0xe8a030).fillCircle(x, y, 2.5);
        }
    }

    addCandle(x) {
        const flameY = 352;
        this.graphics.fillStyle(0x3a3f42).fillRect(x - 3, 394, 6, 84).fillRect(x - 13, 474, 26, 7).fillRect(x - 10, 390, 20, 5);
        this.graphics.fillStyle(0xf4ecd0).fillRect(x - 5, flameY + 8, 10, 31);
        const flame = this.scene.add.ellipse(x, flameY, 8, 17, 0xffd060);
        const glow = this.scene.add.circle(x, flameY, 62, 0xffb050, 0.18).setBlendMode(Phaser.BlendModes.ADD);
        this.stage.add([flame, glow]);
        this.scene.tweens.add({ targets: [flame, glow], scale: 1.14, duration: 380 + x % 90, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }
}
