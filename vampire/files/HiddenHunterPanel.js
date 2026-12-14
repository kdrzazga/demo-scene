class HiddenHunterPanel extends HunterPanel {
    constructor(scene, hunter, x, fight, callbacks) {
        super(scene, hunter, x, fight, callbacks);
        this.revealedActions = 0;
        this.placing = false;
        this.portrait.setInteractive({ useHandCursor: true }).on('pointerdown', () => callbacks.onTarget(hunter));
        this.zombieToken.on('pointerdown', () => callbacks.onZombie(hunter));
        this.aimFrame = scene.add.rectangle(this.portraitX, 480, 138, 170).setStrokeStyle(6, 0xfff2a8).setVisible(false);
        this.aimText = scene.add.text(this.portraitX, 480, 'ATTACK', { ...this.styles.make(22, '#fff2a8'), fontStyle: 'bold', stroke: '#000000', strokeThickness: 6 })
            .setOrigin(0.5).setVisible(false);
        scene.tweens.add({ targets: [this.aimFrame, this.aimText], alpha: 0.35, duration: 500, yoyo: true, repeat: -1, ease: 'Sine.easeInOut' });
    }

    choose() {}

    takeBack() {}

    setAimable(isAimable) {
        this.aimFrame.setVisible(isAimable);
        this.aimText.setVisible(isAimable);
    }

    beginClash() {
        this.plan = [];
        this.playedActions = 0;
        this.revealedActions = 0;
        this.currentAction = null;
        this.placing = true;
        this.setTargeted(false);
        this.refreshChips();
        this.showZombie();
    }

    showAction(actionIndex) {
        if (this.isPresent()) {
            this.revealedActions = actionIndex + 1;
        }
        this.currentAction = actionIndex;
        this.placing = false;
        this.setAimable(false);
        this.setTargeted(false);
        this.refreshChips();
        this.showZombie();
    }

    setTargeted(isTargeted) {
        this.targetFrame.setVisible(isTargeted);
    }

    refreshChips() {
        for (const token of this.chipTokens) {
            const copies = this.fight.copiesLeft(this.hunter, token.chip.key);
            token.showCopies(copies);
            token.setAlpha(copies > 0 ? 1 : 0.2);
        }
        this.slots.forEach((slot, index) => {
            const isRevealed = index < this.revealedActions && index < this.plan.length;
            slot.setVisible(isRevealed || this.isPresent());
            slot.show(isRevealed ? this.chipCatalog.find(this.plan[index]) : this.chipCatalog.hunterBack);
            slot.setAlpha(isRevealed && index !== this.currentAction ? 0.35 : 1);
        });
    }

    showZombie() {
        const zombie = this.isPresent() ? this.fight.zombieBlocking(this.hunter) : null;
        const canPlace = this.placing && this.isPresent() && this.callbacks.hasSpareZombie();
        this.zombieToken.setVisible(zombie !== null || canPlace).setAlpha(zombie ? 1 : 0.3);
        this.zombieText.setText(zombie ? `Zombie: ${zombie.hp} HP` : canPlace ? 'Place here' : '');
    }
}
