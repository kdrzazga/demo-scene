class VampirePanel {
    constructor(scene, fight, callbacks) {
        this.scene = scene;
        this.fight = fight;
        this.callbacks = callbacks;
        this.styles = new TextStyles();
        this.chipCatalog = new ChipCatalog();
        this.x = 610;
        this.slotSize = 66;
        this.firstSlotX = 738;
        this.slotSpacing = 76;
        this.slotY = 112;
        this.flipDuration = 180;
        const portrait = scene.add.image(this.x, 112, `${fight.vampire.key}-small`);
        portrait.setScale(Math.min(160 / portrait.width, 200 / portrait.height));
        this.healthBar = new HealthBar(scene, this.x, 232, 200, fight.vampire);
        this.slots = Array.from({ length: fight.actionsPerClash }, (unused, index) => this.addSlot(index));
        scene.add.text(1094, 26, `${fight.vampire.name}: chips`, this.styles.make(16, this.styles.gold)).setOrigin(0.5);
        this.chipTokens = fight.chipKinds(fight.vampire).map((key, index) => this.addChip(key, index));
    }

    addSlot(index) {
        const x = this.firstSlotX + index * this.slotSpacing;
        this.scene.add.text(x, this.slotY - 50, `${index + 1}`, this.styles.make(16, this.styles.gold)).setOrigin(0.5);
        const token = new ChipToken(this.scene, x, this.slotY, this.slotSize, this.chipCatalog.vampireBack);
        token.image.setInteractive();
        token.image.on('pointerover', () => this.callbacks.onHint(token.chip));
        return token;
    }

    addChip(key, index) {
        const x = 966 + (index % 5) * 64;
        const y = 76 + Math.floor(index / 5) * 80;
        const token = new ChipToken(this.scene, x, y, 52, this.chipCatalog.find(key));
        token.image.setInteractive();
        token.image.on('pointerover', () => this.callbacks.onHint(token.chip));
        return token;
    }

    beginClash() {
        for (const slot of this.slots) {
            slot.show(this.chipCatalog.vampireBack);
            slot.setAlpha(1);
        }
        this.refreshChips();
    }

    refreshChips() {
        for (const token of this.chipTokens) {
            const copies = this.fight.copiesLeft(this.fight.vampire, token.chip.key);
            token.showCopies(copies);
            token.setAlpha(copies > 0 ? 1 : 0.2);
        }
    }

    reveal(actionIndex, key, onRevealed) {
        const slot = this.slots[actionIndex];
        const image = slot.image;
        this.slots.forEach((other, index) => other.setAlpha(index < actionIndex ? 0.35 : 1));
        this.scene.tweens.add({
            targets: image,
            scaleX: 0,
            duration: this.flipDuration,
            onComplete: () => {
                slot.show(this.chipCatalog.find(key));
                const fullScale = image.scaleX;
                image.scaleX = 0;
                this.scene.tweens.add({ targets: image, scaleX: fullScale, duration: this.flipDuration, onComplete: onRevealed });
            }
        });
    }

    showResult(report) {
        this.healthBar.refresh();
        this.refreshChips();
        if (report.vampireLoss > 0) {
            this.callbacks.onPopup(this.x - 30, 110, `-${report.vampireLoss}`, this.styles.red);
        }
        if (report.healing > 0) {
            this.callbacks.onPopup(this.x + 40, 110, `+${report.healing}`, this.styles.green);
        }
    }
}
