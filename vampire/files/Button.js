class Button {
    constructor(scene, x, y, width, label, onClick) {
        this.styles = new TextStyles();
        this.enabled = true;
        this.idleColor = 0x4b1a20;
        this.hoverColor = 0x7a2730;
        this.disabledColor = 0x241a1c;
        this.box = scene.add.rectangle(x, y, width, 38, this.idleColor).setStrokeStyle(2, 0xa57b35);
        this.text = scene.add.text(x, y, label, this.styles.make(17, this.styles.gold)).setOrigin(0.5);
        this.box.setInteractive({ useHandCursor: true });
        this.box.on('pointerover', () => this.paint(this.hoverColor));
        this.box.on('pointerout', () => this.paint(this.idleColor));
        this.box.on('pointerdown', () => {
            if (this.enabled) {
                onClick();
            }
        });
    }

    paint(color) {
        this.box.setFillStyle(this.enabled ? color : this.disabledColor);
    }

    setLabel(label) {
        this.text.setText(label);
        return this;
    }

    setVisible(visible) {
        this.box.setVisible(visible);
        this.text.setVisible(visible);
        return this;
    }

    setEnabled(enabled) {
        this.enabled = enabled;
        this.text.setAlpha(enabled ? 1 : 0.4);
        this.paint(this.idleColor);
        return this;
    }
}
