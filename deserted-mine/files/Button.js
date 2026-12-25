class Button {
    constructor(scene, x, y, width, height, label, onClick) {
        this.isHighlighted = false;
        this.isHovered = false;
        this.colors = { idle: 0x2e241a, hover: 0x453523, highlighted: 0x7a5520, border: 0x9c7a3e };
        this.background = scene.add.rectangle(x, y, width, height, this.colors.idle)
            .setStrokeStyle(1, this.colors.border)
            .setInteractive({ useHandCursor: true });
        const styles = new TextStyles();
        this.text = scene.add.text(x, y, label, styles.make(16, styles.white)).setOrigin(0.5);
        this.text.setScale(Math.min(1, (width - 12) / this.text.width));
        this.background.on('pointerover', () => this.setHovered(true));
        this.background.on('pointerout', () => this.setHovered(false));
        this.background.on('pointerdown', () => {
            new SoundBoard(scene).play('click');
            onClick();
        });
    }

    setHovered(isHovered) {
        this.isHovered = isHovered;
        this.repaint();
    }

    setHighlighted(isHighlighted) {
        this.isHighlighted = isHighlighted;
        this.repaint();
        return this;
    }

    repaint() {
        const idleColor = this.isHovered ? this.colors.hover : this.colors.idle;
        this.background.setFillStyle(this.isHighlighted ? this.colors.highlighted : idleColor);
    }

    destroy() {
        this.background.destroy();
        this.text.destroy();
    }
}
