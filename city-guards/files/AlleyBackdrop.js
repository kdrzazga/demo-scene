class AlleyBackdrop extends StreetBackdrop {
    constructor(scene, stage, bottom) {
        super(scene, stage, bottom, true);
        this.darknessLeft = 430;
        this.darknessRight = 860;
        this.deepestDarkness = 0.88;
        this.stripWidth = 10;
        this.eyeColor = 0xffe14a;
    }

    paint() {
        this.paintSky(true);
        this.paintHouses(-40, this.width);
        this.paintCobbles();
        this.addStreetLamp(210);
    }

    spreadDarkness() {
        const shadow = this.add(this.scene.add.graphics());
        for (let x = this.darknessLeft; x < this.width; x += this.stripWidth) {
            const depth = Math.min(1, (x - this.darknessLeft) / (this.darknessRight - this.darknessLeft));
            shadow.fillStyle(0x020308, depth * this.deepestDarkness).fillRect(x, 0, this.stripWidth, this.bottom);
        }
    }

    async blinkEyes(x, y) {
        const eyes = [x - 7, x + 7].map(eyeX => this.add(this.scene.add.circle(eyeX, y, 3, this.eyeColor).setAlpha(0)));
        await new Promise(resolve => this.scene.tweens.add({
            targets: eyes, alpha: 1, duration: 160, hold: 520, yoyo: true, repeat: 1, repeatDelay: 220, onComplete: resolve
        }));
        eyes.forEach(eye => eye.destroy());
    }
}
