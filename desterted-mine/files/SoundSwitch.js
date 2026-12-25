class SoundSwitch {
    constructor(scene, x, y) {
        const styles = new TextStyles();
        this.scene = scene;
        this.label = scene.add.text(x, y, '', styles.make(12, styles.dim)).setOrigin(1, 1).setDepth(1100)
            .setInteractive({ useHandCursor: true })
            .on('pointerdown', () => this.toggle());
        scene.input.keyboard.on('keydown-M', () => this.toggle());
        this.refresh();
    }

    toggle() {
        this.scene.sound.mute = !this.scene.sound.mute;
        this.refresh();
    }

    refresh() {
        this.label.setText(`Sound: ${this.scene.sound.mute ? 'off' : 'on'} (M)`);
    }
}
