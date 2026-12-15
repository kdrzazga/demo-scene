class VampirePlanPanel extends VampirePanel {
    constructor(scene, fight, callbacks) {
        super(scene, fight, callbacks);
        this.plan = [];
        this.playedActions = 0;
        this.targetTexts = this.slots.map((slot, index) => scene.add.text(this.firstSlotX + index * this.slotSpacing, this.slotY + 54, '',
            { ...this.styles.make(12), align: 'center' }).setOrigin(0.5, 0));
        this.chipTokens.forEach(token => this.makeClickable(token, () => callbacks.onVampireChip(token.chip.key)));
        this.slots.forEach((slot, index) => this.makeClickable(slot, () => callbacks.onVampireSlot(index)));
    }

    makeClickable(token, onClick) {
        token.image.input.cursor = 'pointer';
        token.image.on('pointerdown', onClick);
    }

    beginClash() {
        this.playedActions = 0;
        this.changePlan([]);
    }

    changePlan(plan) {
        this.plan = plan;
        this.slots.forEach((slot, index) => {
            const choice = this.plan[index];
            slot.show(choice ? this.chipCatalog.find(choice.chip) : this.chipCatalog.vampireBack);
            slot.setAlpha(choice ? 1 : 0.25);
            this.targetTexts[index].setText(choice ? this.describeTargets(choice) : '');
        });
        this.refreshChips();
    }

    showAimed(key) {
        const index = this.plan.length;
        if (key && index < this.slots.length) {
            this.slots[index].show(this.chipCatalog.find(key));
            this.slots[index].setAlpha(0.7);
            this.targetTexts[index].setText(key === 'scare' ? 'Scare\nwhom?' : 'Attack\nwhom?');
        }
    }

    describeTargets(choice) {
        return choice.targets.map(key => this.fight.hunters.find(hunter => hunter.key === key).name.split(' ').pop()).join('\n');
    }

    planIsComplete() {
        return this.plan.length === this.fight.actionsPerClash;
    }

    copiesToPlan(key) {
        const waiting = this.plan.slice(this.playedActions).filter(choice => choice.chip === key).length;
        return this.fight.playableCopies(this.fight.vampire, key) - waiting;
    }

    refreshChips() {
        for (const token of this.chipTokens) {
            const copies = this.copiesToPlan(token.chip.key);
            token.showCopies(copies);
            token.setAlpha(copies > 0 ? 1 : 0.2);
        }
    }

    reveal(actionIndex, key, onRevealed) {
        this.slots.forEach((slot, index) => slot.setAlpha(index === actionIndex ? 1 : 0.35));
        onRevealed();
    }

    showResult(report) {
        this.playedActions += 1;
        super.showResult(report);
    }
}
