class HunterPanel {
    constructor(scene, hunter, x, fight, callbacks) {
        this.scene = scene;
        this.hunter = hunter;
        this.x = x;
        this.fight = fight;
        this.callbacks = callbacks;
        this.styles = new TextStyles();
        this.chipCatalog = new ChipCatalog();
        this.portraitX = x - 130;
        this.slotY = 318;
        this.slotSize = 60;
        this.firstSlotX = x - 152;
        this.slotSpacing = 78;
        this.chipSize = 52;
        this.plan = [];
        this.playedActions = 0;
        this.currentAction = null;
        this.choosing = false;
        this.targetFrame = scene.add.rectangle(this.portraitX, 480, 138, 170).setStrokeStyle(5, 0xff3b30).setVisible(false);
        this.portrait = scene.add.image(this.portraitX, 480, `${hunter.key}-small`).setDisplaySize(128, 160);
        scene.add.text(this.portraitX, 380, hunter.name, this.styles.make(17, this.styles.gold)).setOrigin(0.5);
        this.healthBar = new HealthBar(scene, this.portraitX, 580, 138, hunter);
        this.status = scene.add.text(this.portraitX, 604, '', this.styles.make(15, this.styles.red)).setOrigin(0.5);
        this.slots = Array.from({ length: fight.actionsPerClash }, (unused, index) => this.addSlot(index));
        this.zombieX = x + 110;
        this.zombieToken = scene.add.image(this.zombieX, this.slotY, 'zombie').setDisplaySize(60, 60).setVisible(false).setInteractive();
        this.zombieToken.on('pointerover', () => callbacks.onHint(this.chipCatalog.zombie));
        this.zombieText = scene.add.text(this.zombieX, this.slotY + 39, '', this.styles.make(13, this.styles.green)).setOrigin(0.5);
        this.chipTokens = fight.chipKinds(hunter).map((key, index) => this.addChip(key, index));
    }

    addSlot(index) {
        const x = this.firstSlotX + index * this.slotSpacing;
        this.scene.add.circle(x, this.slotY, this.slotSize / 2 + 3).setStrokeStyle(2, 0x6b4a1d);
        this.scene.add.text(x, this.slotY, `${index + 1}`, this.styles.make(22, '#6b4a1d')).setOrigin(0.5);
        const token = new ChipToken(this.scene, x, this.slotY, this.slotSize, this.chipCatalog.hunterBack);
        token.image.setInteractive({ useHandCursor: true });
        token.image.on('pointerdown', () => this.takeBack(index));
        token.image.on('pointerover', () => this.callbacks.onHint(token.chip));
        return token;
    }

    addChip(key, index) {
        const x = this.x - 28 + (index % 4) * 70;
        const y = 416 + Math.floor(index / 4) * 76;
        const token = new ChipToken(this.scene, x, y, this.chipSize, this.chipCatalog.find(key));
        token.image.setInteractive({ useHandCursor: true });
        token.image.on('pointerdown', () => this.choose(key));
        token.image.on('pointerover', () => this.callbacks.onHint(token.chip));
        return token;
    }

    isPresent() {
        return this.fight.activeHunters().includes(this.hunter);
    }

    choose(key) {
        if (!this.choosing || this.planIsComplete() || this.copiesToPlan(key) === 0) {
            return;
        }
        this.plan.push(key);
        this.refreshChips();
        this.callbacks.onChoose();
    }

    takeBack(slotIndex) {
        if (!this.choosing) {
            return;
        }
        this.plan.splice(slotIndex, 1);
        this.refreshChips();
        this.callbacks.onChoose();
    }

    copiesToPlan(key) {
        const waiting = this.plan.slice(this.playedActions).filter(plannedKey => plannedKey === key).length;
        return this.fight.copiesLeft(this.hunter, key) - waiting;
    }

    planIsComplete() {
        return this.plan.length === this.fight.actionsPerClash;
    }

    beginClash() {
        this.plan = [];
        this.playedActions = 0;
        this.currentAction = null;
        this.choosing = this.isPresent();
        this.targetFrame.setVisible(false);
        this.refreshChips();
        this.showZombie();
    }

    showAction(actionIndex) {
        this.choosing = false;
        this.currentAction = this.isPresent() ? actionIndex : -1;
        this.targetFrame.setVisible(false);
        this.refreshChips();
    }

    refreshChips() {
        for (const token of this.chipTokens) {
            const copies = this.copiesToPlan(token.chip.key);
            token.showCopies(copies);
            token.setAlpha(this.choosing && copies > 0 ? 1 : 0.2);
        }
        this.slots.forEach((slot, index) => {
            slot.setVisible(index < this.plan.length);
            if (index < this.plan.length) {
                slot.show(this.chipCatalog.find(this.plan[index]));
                slot.setAlpha(this.currentAction === null || this.currentAction === index ? 1 : 0.35);
            }
        });
    }

    showZombie() {
        const zombie = this.isPresent() ? this.fight.zombieBlocking(this.hunter) : null;
        this.zombieToken.setVisible(zombie !== null);
        this.zombieText.setText(zombie ? `Zombie: ${zombie.hp} HP` : '');
    }

    showResult(result) {
        this.targetFrame.setVisible(result.targeted);
        this.playedActions += 1;
        this.healthBar.refresh();
        this.refreshChips();
        this.showZombie();
        if (result.hunterLoss > 0) {
            this.callbacks.onPopup(this.portraitX, 470, `-${result.hunterLoss}`, this.styles.red);
        }
        if (result.knockedOut) {
            this.status.setText('Dead').setColor(this.styles.red);
        } else if (result.fled) {
            this.status.setText('Got away').setColor(this.styles.green);
        } else if (this.hunter.infected) {
            this.status.setText('Infected');
        }
        this.portrait.setAlpha(this.isPresent() ? 1 : 0.3);
    }
}
