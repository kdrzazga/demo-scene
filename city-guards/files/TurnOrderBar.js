class TurnOrderBar {
    constructor(scene, y, width) {
        this.scene = scene;
        this.y = y;
        this.width = width;
        this.slots = [];
    }

    show(fighters) {
        const styles = new TextStyles();
        const slotWidth = this.slotWidthFor(fighters.length);
        this.slots = fighters.map((fighter, index) => {
            const x = this.slotX(index, fighters.length);
            const box = this.scene.add.rectangle(x, this.y, slotWidth - 6, 28, fighter.isGuard ? 0x2e3a2a : 0x46241c)
                .setStrokeStyle(1, 0x5a4630);
            const label = this.scene.add.text(x, this.y, fighter.name, styles.make(12, styles.white)).setOrigin(0.5);
            label.setScale(Math.min(1, (slotWidth - 12) / label.width));
            return { fighter, box, label };
        });
    }

    slotWidthFor(count) {
        return Math.min(126, (this.width - 20) / count);
    }

    slotX(index, count) {
        const slotWidth = this.slotWidthFor(count);
        return (this.width - slotWidth * (count - 1)) / 2 + index * slotWidth;
    }

    arrange(fighters) {
        for (const { fighter, box, label } of this.slots) {
            const x = this.slotX(fighters.indexOf(fighter), fighters.length);
            box.setX(x);
            label.setX(x);
        }
    }

    highlight(fighter) {
        for (const slot of this.slots) {
            const isCurrent = slot.fighter === fighter;
            slot.box.setStrokeStyle(isCurrent ? 3 : 1, isCurrent ? 0xe8b64c : 0x5a4630);
        }
    }

    markDead(fighter) {
        const slot = this.slots.find(candidate => candidate.fighter === fighter);
        if (!slot) return;
        slot.box.setAlpha(0.3);
        slot.label.setAlpha(0.3);
    }
}
