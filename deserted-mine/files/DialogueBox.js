class DialogueBox {
    constructor(scene) {
        this.scene = scene;
        this.x = 640;
        this.y = 400;
        this.width = 760;
        this.height = 130;
        this.depth = 1200;
        this.styles = new TextStyles();
    }

    async play(lines) {
        for (const line of lines) await this.show(line);
    }

    show({ name, look, text }) {
        const left = this.x - this.width / 2;
        const top = this.y - this.height / 2;
        new SoundBoard(this.scene).play('page');
        const parts = [
            this.scene.add.rectangle(this.x, this.y, this.width, this.height, 0x17110c, 0.95).setStrokeStyle(2, 0x9c7a3e),
            new TextureFactory(this.scene).addFigure(look, left + 70, this.y, 1).setOrigin(0.5),
            this.scene.add.text(left + 145, top + 16, name, this.styles.make(18, this.styles.gold)),
            this.scene.add.text(left + 145, top + 46, text, this.styles.make(18, this.styles.white, {
                wordWrap: { width: this.width - 175 }
            })),
            this.scene.add.text(left + this.width - 14, top + this.height - 10, 'click to go on', this.styles.make(12, this.styles.dim))
                .setOrigin(1, 1)
        ];
        const clickArea = this.scene.add.zone(0, 0, 1280, 720).setOrigin(0).setInteractive();
        parts.push(clickArea);
        parts.forEach(part => part.setDepth(this.depth));
        return new Promise(resolve => clickArea.once('pointerdown', () => {
            parts.forEach(part => part.destroy());
            resolve();
        }));
    }
}
