class SewerBackdrop {
    constructor(scene, width, floorTop, floorBottom, seed, shadeNumber = 0) {
        this.scene = scene;
        this.shades = [null, 0x7a4aa0, 0xa03c38, 0x8a6030, 0x9098a0];
        this.shade = this.shades[shadeNumber % this.shades.length];
        this.shadeStrength = 38;
        this.width = width;
        this.floorTop = floorTop;
        this.floorBottom = floorBottom;
        this.wallTop = 46;
        this.channelTop = floorBottom - 34;
        this.random = new Phaser.Math.RandomDataGenerator([String(seed)]);
        this.graphics = scene.add.graphics();
        this.paintBricks();
        this.paintArches([this.random.between(170, 270), this.random.between(1000, 1110)]);
        this.paintPipe(this.random.between(560, 720));
        this.paintFloor();
        this.paintWater();
        this.addRipples();
        this.addLantern(430);
        this.addLantern(850);
        this.addMist();
        this.addPassingRat();
    }

    stone(color) {
        if (this.shade === null) return color;
        const { r, g, b } = Phaser.Display.Color.Interpolate.ColorWithColor(
            Phaser.Display.Color.ValueToColor(color), Phaser.Display.Color.ValueToColor(this.shade), 100, this.shadeStrength);
        return Phaser.Display.Color.GetColor(Math.round(r), Math.round(g), Math.round(b));
    }

    paintBricks() {
        this.graphics.fillStyle(0x141a18).fillRect(0, 0, this.width, this.floorTop);
        const brickWidth = 46;
        const brickHeight = 17;
        for (let row = 0; this.wallTop + row * brickHeight < this.floorTop; row++) {
            const offset = row % 2 === 0 ? 0 : -brickWidth / 2;
            for (let x = offset; x < this.width; x += brickWidth) {
                this.graphics.fillStyle(this.stone(this.random.pick([0x2c3632, 0x323d37, 0x29322f, 0x37423a])));
                this.graphics.fillRect(x + 1, this.wallTop + row * brickHeight + 1, brickWidth - 2, brickHeight - 2);
            }
        }
        for (let patch = 0; patch < 26; patch++) {
            this.graphics.fillStyle(0x5c7a34, 0.28).fillEllipse(this.random.between(0, this.width),
                this.random.between(this.wallTop + 30, this.floorTop), this.random.between(24, 80), this.random.between(8, 22));
        }
    }

    paintArches(positions) {
        for (const x of positions) {
            this.graphics.fillStyle(this.stone(0x4a5650)).fillEllipse(x, this.floorTop - 42, 212, 168);
            this.graphics.fillStyle(0x060a09).fillEllipse(x, this.floorTop - 38, 176, 144);
            this.graphics.lineStyle(5, 0x3a3f42);
            for (let bar = -60; bar <= 60; bar += 24) {
                const halfHeight = 72 * Math.sqrt(1 - (bar / 88) ** 2);
                this.graphics.lineBetween(x + bar, this.floorTop - 38 - halfHeight, x + bar, this.floorTop);
            }
        }
    }

    paintPipe(x) {
        this.graphics.fillStyle(0x5a4a3c).fillCircle(x, 104, 27);
        this.graphics.fillStyle(0x0b0f0e).fillCircle(x, 104, 19);
        this.graphics.fillStyle(0x6f9a4a, 0.55).fillRect(x - 7, 112, 14, this.floorTop - 112);
    }

    paintFloor() {
        const farStone = this.stone(0x3a443e);
        const nearStone = this.stone(0x232b28);
        this.graphics.fillGradientStyle(farStone, farStone, nearStone, nearStone, 1)
            .fillRect(0, this.floorTop, this.width, this.floorBottom - this.floorTop);
        for (let slab = 0; slab < 70; slab++) {
            const x = this.random.between(0, this.width);
            const y = this.random.between(this.floorTop + 8, this.channelTop - 12);
            this.graphics.lineStyle(2, 0x1c2321, 0.7).strokeRect(x, y, this.random.between(40, 96), this.random.between(12, 22));
        }
    }

    paintWater() {
        this.graphics.fillStyle(0x161c1a).fillRect(0, this.channelTop - 6, this.width, 8);
        this.graphics.fillGradientStyle(0x3f6a3a, 0x3f6a3a, 0x24452c, 0x24452c, 1)
            .fillRect(0, this.channelTop, this.width, this.floorBottom - this.channelTop);
    }

    addRipples() {
        for (let index = 0; index < 18; index++) {
            const ripple = this.scene.add.rectangle(this.random.between(0, this.width),
                this.random.between(this.channelTop + 6, this.floorBottom - 5), this.random.between(24, 70), 2, 0xa8e08a, 0.35);
            this.scene.tweens.add({
                targets: ripple, x: ripple.x + 70, alpha: 0, duration: this.random.between(2200, 4600), repeat: -1, ease: 'Sine.easeInOut'
            });
        }
    }

    addMist() {
        for (let index = 0; index < 7; index++) {
            const mist = this.scene.add.ellipse(this.random.between(0, this.width), this.random.between(this.floorTop - 10, this.channelTop),
                this.random.between(320, 560), this.random.between(40, 80), 0xa8c8a0, 0.045);
            this.scene.tweens.add({
                targets: mist, x: mist.x + this.random.between(-160, 160), alpha: 0.3,
                duration: this.random.between(5000, 9000), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
            });
        }
    }

    addPassingRat() {
        const rat = this.scene.add.image(-60, this.floorTop + 9, 'giantRat').setOrigin(0.5, 0.96).setScale(new TextureFactory(this.scene).scaleFor(0.3)).setTint(0x6a6a70);
        this.scene.tweens.add({
            targets: rat, x: this.width + 60, duration: 5200, delay: this.random.between(2500, 12000), repeat: -1, repeatDelay: 16000
        });
        this.scene.tweens.add({ targets: rat, y: '-=3', duration: 110, yoyo: true, repeat: -1 });
    }

    addLantern(x) {
        const y = 128;
        this.graphics.lineStyle(3, 0x15100c).lineBetween(x, this.wallTop, x, y - 16);
        this.graphics.fillStyle(0x15100c).fillRect(x - 11, y - 17, 22, 5).fillRect(x - 11, y + 12, 22, 5);
        const glows = [230, 150, 80].map(size =>
            this.scene.add.circle(x, y, size / 2, 0xffb050, 0.08).setBlendMode(Phaser.BlendModes.ADD));
        const flame = this.scene.add.ellipse(x, y, 11, 20, 0xffd27a);
        this.graphics.fillStyle(0xffc060, 0.1).fillEllipse(x, this.floorTop + 70, 330, 110);
        this.graphics.fillStyle(0xffd890, 0.28).fillEllipse(x, this.channelTop + 16, 90, 9).fillEllipse(x + 14, this.channelTop + 25, 54, 5);
        this.scene.tweens.add({
            targets: [...glows, flame], scaleX: 1.1, scaleY: 1.16,
            duration: this.random.between(300, 460), yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
    }
}
