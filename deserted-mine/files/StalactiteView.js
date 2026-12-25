class StalactiteView {
    constructor(scene, x) {
        this.scene = scene;
        this.length = 96;
        const top = 62;
        const shade = scene.add.triangle(0, 0, 0, 0, 44, 0, 23, this.length, 0x6d5c4a).setOrigin(0.5, 0).setStrokeStyle(2, 0x0b0705);
        const light = scene.add.triangle(-6, 0, 0, 0, 16, 0, 12, this.length * 0.8, 0xa08a6e).setOrigin(0.5, 0);
        this.container = scene.add.container(x, top, [shade, light]).setDepth(240);
        this.swaying = scene.tweens.add({
            targets: this.container, angle: { from: -1.5, to: 1.5 }, duration: 900, yoyo: true, repeat: -1, ease: 'Sine.easeInOut'
        });
    }

    centerY() {
        return this.container.y + this.length * 0.3;
    }

    fallOn(targetView, duration) {
        this.swaying.stop();
        this.container.setDepth(860);
        this.scene.tweens.add({
            targets: this.container, x: targetView.container.x, y: targetView.centerY() - this.length, duration, ease: 'Quad.easeIn',
            onComplete: () => this.container.destroy()
        });
    }
}
