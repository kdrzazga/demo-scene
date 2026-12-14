class ChipToken {
    constructor(scene, x, y, size, chip) {
        this.size = size;
        this.labelGap = 9;
        const styles = new TextStyles();
        this.image = scene.add.image(x, y, chip.key);
        this.label = scene.add.text(x, y + size / 2 + this.labelGap, '', styles.make(12, styles.gold)).setOrigin(0.5);
        this.badge = scene.add.text(x + size / 2 - 5, y - size / 2 + 6, '', { ...styles.make(15, '#ffffff'), stroke: '#000000', strokeThickness: 4 }).setOrigin(0.5);
        this.show(chip);
    }

    showCopies(copies) {
        this.badge.setText(copies > 1 ? `x${copies}` : '');
    }

    show(chip) {
        this.chip = chip;
        this.image.setTexture(chip.key).setDisplaySize(this.size, this.size);
        this.label.setText(chip.name);
    }

    setAlpha(alpha) {
        this.image.setAlpha(alpha);
        this.label.setAlpha(alpha);
        this.badge.setAlpha(alpha);
    }

    setVisible(visible) {
        this.image.setVisible(visible);
        this.label.setVisible(visible);
        this.badge.setVisible(visible);
    }
}
