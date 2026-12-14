class MapToken {
    constructor(scene, characterKey, size, onClick) {
        this.scene = scene;
        this.size = size;
        this.halo = scene.add.circle(0, 0, size / 2 + 3, 0xfff2a8).setDepth(5).setVisible(false);
        this.image = scene.add.image(0, 0, `${characterKey}-token`).setDisplaySize(size, size).setDepth(6);
        if (onClick) {
            this.image.setInteractive({ useHandCursor: true }).on('pointerdown', onClick);
        }
    }

    place(x, y, animated) {
        const parts = [this.image, this.halo];
        this.scene.tweens.killTweensOf(parts);
        if (animated) {
            this.scene.tweens.add({ targets: parts, x: x, y: y, duration: 380, ease: 'Sine.easeInOut' });
        } else {
            parts.forEach(part => part.setPosition(x, y));
        }
    }

    setSelected(selected) {
        this.halo.setVisible(selected);
    }

    setVisible(visible) {
        this.image.setVisible(visible);
        return this;
    }

    setJailed(isJailed) {
        if (isJailed) {
            this.image.setTint(0x6d6d88);
        } else {
            this.image.clearTint();
        }
        return this;
    }

    setAlpha(alpha) {
        this.image.setAlpha(alpha);
        return this;
    }
}
