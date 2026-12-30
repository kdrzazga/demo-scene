class Actor {
    constructor(scene, stage, { look, x, y, metres = 1.75, isFacingLeft = false }) {
        this.scene = scene;
        this.stage = stage;
        this.pixelsPerMetre = 88;
        this.figureHeight = 100;
        this.stepLength = 34;
        this.fullScale = new TextureFactory(scene).scaleFor(metres * this.pixelsPerMetre / this.figureHeight);
        this.image = scene.add.image(0, 0, look).setOrigin(0.46, 0.94).setScale(this.fullScale);
        this.body = scene.add.container(x, y, [this.image]);
        stage.add(this.body);
        this.face(isFacingLeft);
    }

    face(isLeft) {
        this.image.setFlipX(isLeft).setOrigin(isLeft ? 0.54 : 0.46, 0.94);
        return this;
    }

    wear(look) {
        this.image.setTexture(look);
        return this;
    }

    animate(settings) {
        return new Promise(resolve => this.scene.tweens.add({ ...settings, onComplete: resolve }));
    }

    async walkTo(x, speed = 170) {
        const distance = Math.abs(x - this.body.x);
        const duration = distance / speed * 1000;
        const stepDuration = this.stepLength / speed * 1000;
        this.face(x < this.body.x);
        const bobbing = this.scene.tweens.add({
            targets: this.image, y: -6, angle: { from: -3, to: 3 }, duration: stepDuration, yoyo: true, repeat: -1, ease: 'Sine.easeInOut',
            onRepeat: () => this.scene.soundBoard.play('step')
        });
        await this.animate({ targets: this.body, x, duration });
        bobbing.stop();
        this.image.setPosition(0, 0).setAngle(0);
    }

    async leapTo(x, y, height, duration) {
        this.face(x < this.body.x);
        this.scene.tweens.add({ targets: this.image, y: -height, duration: duration / 2, yoyo: true, ease: 'Quad.easeOut' });
        await this.animate({ targets: this.body, x, y, duration });
        this.image.setY(0);
    }

    async climbOut() {
        this.image.setScale(this.fullScale, 0);
        await this.animate({ targets: this.image, scaleY: this.fullScale, duration: 420, ease: 'Back.easeOut' });
    }

    async climbDown() {
        await this.animate({ targets: this.image, scaleY: 0, duration: 380, ease: 'Quad.easeIn' });
        this.body.setVisible(false);
    }

    async lunge(distance) {
        await this.animate({ targets: this.body, x: this.body.x + distance, duration: 110, yoyo: true });
    }

    async startle() {
        await this.animate({ targets: this.image, y: -22, duration: 120, yoyo: true, ease: 'Quad.easeOut' });
    }

    async nod() {
        await this.animate({ targets: this.image, angle: 5, duration: 140, yoyo: true, repeat: 1 });
    }

    lieDown() {
        this.face(false);
        this.image.setAngle(-90).setPosition(0, -14);
        return this;
    }

    flash(color) {
        this.image.setTintFill(color);
        this.scene.time.delayedCall(110, () => this.image.clearTint());
    }

    exclaim(text, color) {
        const styles = new TextStyles();
        const label = this.scene.add.text(this.body.x, this.body.y - this.image.displayHeight - 14, text,
            styles.make(26, color, { stroke: '#120c08', strokeThickness: 5 })).setOrigin(0.5);
        this.stage.add(label);
        this.scene.tweens.add({ targets: label, y: '-=34', alpha: 0, delay: 500, duration: 900, onComplete: () => label.destroy() });
    }
}
